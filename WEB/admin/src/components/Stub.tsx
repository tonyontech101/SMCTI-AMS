// The event ticket, drawn after the 626 x 238 design so organizers can check its details.
export type StubData = { name: string; session: string; date: string; no: string }

export default function Stub({ name, session, date, no }: StubData) {
  return (
    <span className="stub">
      <span className="stub-paper">
        <span className="stub-side">
          <img src="/council.webp" alt="" draggable={false} />
          <b>No. {no}</b>
        </span>
        <span className="stub-notch" />
        <span className="stub-cut" />
        <span className="stub-main">
          <strong>{name}</strong>
          <em>{session}</em>
          <span>{date}</span>
        </span>
      </span>
    </span>
  )
}
