import Logo from './Logo'

// The school ID lanyard, after the approved mockup: a long narrow V, a black side-release
// buckle, and a short strap tab with the MRN mark that goes into the card's slot.
// The viewBox is 200 wide, the card's top edge sits at y=229 and the straps run far above y=0.
const LEFT = 'M-48 -500L77 105H119L-6 -500Z'
const RIGHT = 'M248 -500L123 105H81L206 -500Z'

export default function Lanyard() {
  return (
    <svg className="lanyard" viewBox="0 0 200 290" aria-hidden="true">
      <defs>
        <pattern id="weave" width="4" height="4" patternUnits="userSpaceOnUse">
          <rect width="2" height="2" fill="#fff" opacity="0.13" />
          <rect x="2" y="2" width="2" height="2" fill="#000" opacity="0.18" />
        </pattern>
      </defs>

      {/* left strap, in shadow behind the right one, with the white brush marks */}
      <path d={LEFT} fill="#0a148c" />
      <path d={LEFT} fill="url(#weave)" />
      {[-92, -36, 20].map((y) => (
        <g key={y} transform={`translate(${77 + (y - 105) * 0.207 + 21} ${y}) rotate(78)`}>
          <svg className="lace-mark" x="-16" y="-9" width="32" height="18" overflow="visible">
            <Logo />
          </svg>
        </g>
      ))}

      {/* right strap, with the gold outline lettering */}
      <path d={RIGHT} fill="#1426f2" />
      <path d={RIGHT} fill="url(#weave)" />
      <text
        transform="translate(104 96) rotate(101.7)"
        textAnchor="end"
        y="11"
        fill="none"
        stroke="#f5c510"
        strokeWidth="1.3"
        fontSize="31"
        fontWeight="900"
        letterSpacing="3"
      >
        MRN PASS&#160;&#160;MRN
      </text>

      {/* metal slide and side-release buckle */}
      <rect x="75" y="99" width="50" height="13" rx="3" fill="#20222b" stroke="#6b6f7d" />
      <rect x="83" y="103" width="34" height="4" rx="2" fill="#aab1c6" />
      <path d="M75 114H125V121L119 126V136L126 142L119 150C119 157 123 161 127 163V171H73V163C77 161 81 157 81 150L74 142L81 136V126L75 121Z" fill="#14151b" />
      <path d="M87 120H113L111 148C108 154 92 154 89 148Z" fill="#23252f" />
      <path d="M77 116H123M76 166H124" stroke="#555a6b" strokeWidth="1.5" />

      {/* strap tab with the MRN mark, down into the card slot */}
      <rect x="78" y="170" width="44" height="57" rx="3" fill="#1426f2" />
      <rect x="78" y="170" width="44" height="57" rx="3" fill="url(#weave)" />
      <path d="M82 173v51M118 173v51" stroke="#fff" strokeOpacity="0.45" strokeDasharray="3 2" />
      <svg x="83" y="191" width="34" height="19" color="#fff">
        <Logo />
      </svg>
    </svg>
  )
}
