import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart' show Material;

import '../../../backend/models/alert_settings.dart';
import '../dashboard/home_widgets.dart';

export '../../../backend/models/alert_settings.dart';

const _kPressedHighlight = Color(0xFFF2F4FA);
const _kInactiveSwitchTrack = Color(0xFFD5DAE5);

/// Apple HIG inset-grouped Alert settings screen with custom SVG icons.
class AlertSettingsScreen extends StatefulWidget {
  const AlertSettingsScreen({
    super.key,
    this.initialSettings = const AlertSettings(),
    this.loadSettings,
    this.onChanged,
    this.onSave,
  });

  final AlertSettings initialSettings;
  final Future<AlertSettings>? loadSettings;
  final ValueChanged<AlertSettings>? onChanged;
  final Future<void> Function(AlertSettings next)? onSave;

  @override
  State<AlertSettingsScreen> createState() => _AlertSettingsScreenState();
}

class _AlertSettingsScreenState extends State<AlertSettingsScreen> {
  late AlertSettings _settings = widget.initialSettings;
  late AlertSettings _confirmedSettings = widget.initialSettings;
  late bool _loading = widget.loadSettings != null;
  bool _loadFailed = false;
  int _saveSeq = 0;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    final loadFuture = widget.loadSettings;
    if (loadFuture != null) {
      _loadInitialSettings(loadFuture);
    }
  }

  Future<void> _loadInitialSettings(Future<AlertSettings> future) async {
    try {
      final loaded = await future;
      if (!mounted) return;
      setState(() {
        _settings = loaded;
        _confirmedSettings = loaded;
        _loading = false;
        _loadFailed = false;
        _errorMessage = null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _loadFailed = true;
        _errorMessage =
            'Could not load alert settings. Please go back and try again.';
      });
    }
  }

  Future<void> _update(AlertSettings next) async {
    if (_loading || _loadFailed) return;
    final seq = ++_saveSeq;
    setState(() {
      _settings = next;
      _errorMessage = null;
    });
    widget.onChanged?.call(next);
    if (widget.onSave == null) {
      _confirmedSettings = next;
      return;
    }
    try {
      await widget.onSave!(next);
      // Dashboard persists snapshots in order, including intermediate successes.
      if (mounted) _confirmedSettings = next;
    } catch (_) {
      if (!mounted || seq != _saveSeq) return;
      setState(() {
        _settings = _confirmedSettings;
        _errorMessage = 'Could not save alert settings. Please try again.';
      });
      widget.onChanged?.call(_confirmedSettings);
    }
  }

  void _toggleReminder(AlertReminderLead lead) {
    if (_loading || _loadFailed || !_settings.allowAlerts) return;
    HapticFeedback.selectionClick();
    final updated = Set<AlertReminderLead>.from(_settings.reminderLeads);
    if (!updated.remove(lead)) {
      updated.add(lead);
    }
    _update(_settings.copyWith(reminderLeads: updated));
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final canEdit = !_loading && !_loadFailed;
    final enabled = canEdit && _settings.allowAlerts;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(
        statusBarColor: CupertinoColors.transparent,
        systemNavigationBarColor: kHomeBg,
        systemNavigationBarIconBrightness: Brightness.dark,
        systemNavigationBarContrastEnforced: false,
      ),
      child: Material(
        color: kHomeBg,
        child: SafeArea(
          bottom: false,
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: ListView(
                padding: EdgeInsets.fromLTRB(16, 4, 16, bottomInset + 20),
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: _CircularBackButton(
                      key: const Key('alert-settings-back-button'),
                      onPressed: () =>
                          Navigator.of(context).maybePop(_settings),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: Semantics(
                          header: true,
                          child: const Text(
                            'Alert settings',
                            style: TextStyle(
                              color: kHomeInk,
                              fontSize: 31,
                              height: 1.12,
                              letterSpacing: -0.9,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                      if (_loading) ...[
                        const SizedBox(width: 10),
                        const CupertinoActivityIndicator(),
                      ],
                    ],
                  ),
                  if (_errorMessage != null) ...[
                    const SizedBox(height: 12),
                    Semantics(
                      liveRegion: true,
                      child: Container(
                        key: const Key('alert-settings-error-banner'),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 11,
                        ),
                        decoration: const ShapeDecoration(
                          color: Color(0xFFFEF2F2),
                          shape: RoundedSuperellipseBorder(
                            borderRadius: BorderRadius.all(Radius.circular(14)),
                            side: BorderSide(color: Color(0xFFFECACA)),
                          ),
                        ),
                        child: Text(
                          _errorMessage!,
                          style: const TextStyle(
                            color: kHomeAlertRed,
                            fontSize: 13.5,
                            height: 1.3,
                            fontWeight: FontWeight.w600,
                            letterSpacing: -0.1,
                          ),
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  AnimatedOpacity(
                    duration: const Duration(milliseconds: 180),
                    opacity: canEdit ? 1.0 : 0.45,
                    child: IgnorePointer(
                      ignoring: !canEdit,
                      child: _GroupedCard(
                        children: [
                          _SwitchSettingRow(
                            iconAsset: 'assets/icons/settings_allow_alerts.svg',
                            title: 'Allow alerts',
                            subtitle: 'Sent to this phone',
                            switchKey: const Key('alert-allow-switch'),
                            value: _settings.allowAlerts,
                            enabled: canEdit,
                            onChanged: (value) {
                              HapticFeedback.selectionClick();
                              _update(_settings.copyWith(allowAlerts: value));
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                  AnimatedOpacity(
                    duration: const Duration(milliseconds: 180),
                    opacity: enabled ? 1.0 : 0.45,
                    child: IgnorePointer(
                      ignoring: !enabled,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const _SectionHeader('Remind me'),
                          _GroupedCard(
                            dividerIndent: 18,
                            children: [
                              for (final lead in AlertReminderLead.values)
                                _ReminderOptionRow(
                                  lead: lead,
                                  selected: _settings.reminderLeads.contains(
                                    lead,
                                  ),
                                  enabled: enabled,
                                  onTap: () => _toggleReminder(lead),
                                ),
                            ],
                          ),
                          const _SectionHeader('What to send'),
                          _GroupedCard(
                            dividerIndent: 56,
                            children: [
                              _SwitchSettingRow(
                                iconAsset:
                                    'assets/icons/settings_required_events.svg',
                                title: 'Required events',
                                subtitle: 'Before tap-in opens',
                                switchKey: const Key('alert-required-switch'),
                                value: _settings.requiredEvents,
                                enabled: enabled,
                                onChanged: (value) {
                                  HapticFeedback.selectionClick();
                                  _update(
                                    _settings.copyWith(requiredEvents: value),
                                  );
                                },
                              ),
                              _SwitchSettingRow(
                                iconAsset:
                                    'assets/icons/settings_tap_receipts.svg',
                                title: 'Tap receipts',
                                subtitle: 'Time in and time out',
                                switchKey: const Key('alert-receipts-switch'),
                                value: _settings.tapReceipts,
                                enabled: enabled,
                                onChanged: (value) {
                                  HapticFeedback.selectionClick();
                                  _update(
                                    _settings.copyWith(tapReceipts: value),
                                  );
                                },
                              ),
                              _SwitchSettingRow(
                                iconAsset:
                                    'assets/icons/settings_school_memos.svg',
                                title: 'School memos',
                                subtitle: 'Changes and notices',
                                switchKey: const Key('alert-memos-switch'),
                                value: _settings.schoolMemos,
                                enabled: enabled,
                                onChanged: (value) {
                                  HapticFeedback.selectionClick();
                                  _update(
                                    _settings.copyWith(schoolMemos: value),
                                  );
                                },
                              ),
                              _SwitchSettingRow(
                                iconAsset:
                                    'assets/icons/settings_quiet_hours.svg',
                                title: 'Quiet hours',
                                subtitle: '10:00 PM to 6:00 AM',
                                switchKey: const Key('alert-quiet-switch'),
                                value: _settings.quietHours,
                                enabled: enabled,
                                onChanged: (value) {
                                  HapticFeedback.selectionClick();
                                  _update(
                                    _settings.copyWith(quietHours: value),
                                  );
                                },
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CircularBackButton extends StatelessWidget {
  const _CircularBackButton({super.key, required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return CupertinoButton(
      minimumSize: const Size(44, 44),
      padding: EdgeInsets.zero,
      onPressed: onPressed,
      child: Semantics(
        label: 'Back',
        button: true,
        child: DecoratedBox(
          decoration: const BoxDecoration(
            color: CupertinoColors.white,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: Color(0x0D0C193E),
                blurRadius: 12,
                offset: Offset(0, 3),
              ),
            ],
          ),
          child: SizedBox.square(
            dimension: 42,
            child: Center(
              child: SvgPicture.asset(
                'assets/icons/ui_chevron_left.svg',
                width: 20,
                height: 20,
                colorFilter: const ColorFilter.mode(kHomeInk, BlendMode.srcIn),
                excludeFromSemantics: true,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 18, 4, 8),
      child: Semantics(
        header: true,
        child: Text(
          title,
          style: const TextStyle(
            color: kHomeInk,
            fontSize: 17.5,
            height: 1.2,
            letterSpacing: -0.3,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class _GroupedCard extends StatelessWidget {
  const _GroupedCard({required this.children, this.dividerIndent = 18});

  final List<Widget> children;
  final double dividerIndent;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const ShapeDecoration(
        color: CupertinoColors.white,
        shape: RoundedSuperellipseBorder(borderRadius: kHomeCardRadius),
        shadows: kHomeCardShadow,
      ),
      child: ClipRSuperellipse(
        borderRadius: kHomeCardRadius,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < children.length; i++) ...[
              if (i > 0)
                Padding(
                  padding: EdgeInsets.only(left: dividerIndent),
                  child: const SizedBox(
                    height: 0.75,
                    width: double.infinity,
                    child: ColoredBox(color: kHomeSeparator),
                  ),
                ),
              children[i],
            ],
          ],
        ),
      ),
    );
  }
}

class _ReminderOptionRow extends StatefulWidget {
  const _ReminderOptionRow({
    required this.lead,
    required this.selected,
    required this.enabled,
    required this.onTap,
  });

  final AlertReminderLead lead;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;

  @override
  State<_ReminderOptionRow> createState() => _ReminderOptionRowState();
}

class _ReminderOptionRowState extends State<_ReminderOptionRow> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed == value) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: widget.selected,
      enabled: widget.enabled,
      label: widget.lead.label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: widget.enabled ? (_) => _setPressed(true) : null,
        onTapUp: widget.enabled ? (_) => _setPressed(false) : null,
        onTapCancel: widget.enabled ? () => _setPressed(false) : null,
        onTap: widget.enabled ? widget.onTap : null,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          color: _pressed ? _kPressedHighlight : CupertinoColors.transparent,
          constraints: const BoxConstraints(minHeight: 46),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  widget.lead.label,
                  style: const TextStyle(
                    color: kHomeInk,
                    fontSize: 16,
                    height: 1.24,
                    fontWeight: FontWeight.w500,
                    letterSpacing: -0.2,
                  ),
                ),
              ),
              if (widget.selected) ...[
                const SizedBox(width: 12),
                SvgPicture.asset(
                  'assets/icons/ui_check.svg',
                  key: Key('reminder-check-${widget.lead.keyId}'),
                  width: 19,
                  height: 19,
                  excludeFromSemantics: true,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _SwitchSettingRow extends StatelessWidget {
  const _SwitchSettingRow({
    required this.iconAsset,
    required this.title,
    required this.subtitle,
    required this.switchKey,
    required this.value,
    required this.onChanged,
    this.enabled = true,
  });

  final String iconAsset;
  final String title;
  final String subtitle;
  final Key switchKey;
  final bool value;
  final ValueChanged<bool> onChanged;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return MergeSemantics(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: enabled ? () => onChanged(!value) : null,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 54),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 9, 14, 9),
            child: Row(
              children: [
                SizedBox.square(
                  dimension: 24,
                  child: Center(
                    child: SvgPicture.asset(
                      iconAsset,
                      width: 22,
                      height: 22,
                      excludeFromSemantics: true,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          color: kHomeInk,
                          fontSize: 16,
                          height: 1.24,
                          fontWeight: FontWeight.w600,
                          letterSpacing: -0.2,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: const TextStyle(
                          color: kHomeSecondary,
                          fontSize: 13.5,
                          height: 1.3,
                          letterSpacing: -0.1,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                CupertinoSwitch(
                  key: switchKey,
                  value: value,
                  activeTrackColor: kHomeBlue,
                  inactiveTrackColor: _kInactiveSwitchTrack,
                  onChanged: enabled ? onChanged : null,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
