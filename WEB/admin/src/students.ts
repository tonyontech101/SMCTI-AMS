// Sample students and tap records for the Student lookup design.
// shortcut: replace with the attendance records once the backend team's API exists.

export type Status = 'signed' | 'late' | 'waiting' | 'missing'
export const TOTAL = 20 // activities on the card this semester

// name, date, venue, tap in, tap out, icon, warm tile, joined as; newest first
const EVENTS = [
  ['Foundation Day Opening', '12 Dec', 'SMCT Gymnasium', '7:42 AM', '11:30', 'party', true],
  ['Feast Mass', '8 Dec', 'SMCT Gymnasium', '7:35 AM', '10:15 AM', 'church', true],
  ['Leadership Summit', '28 Nov', 'AVR Hall', '8:12 AM', '11:50 AM', 'flag'],
  ['Nursing Pinning', '21 Nov', 'AVR Hall', '1:02 PM', '4:10 PM', 'pulse'],
  ['Blood Drive', '18 Nov', 'Covered Court', '7:50 AM', '11:30 AM', 'drop', false, 'Participant'],
  ['Research Forum', '13 Nov', 'AVR Hall', '8:15 AM', '11:45 AM', 'flask'],
  ['Career Talk', '6 Nov', 'AVR Hall', '1:00 PM', '3:50 PM', 'mic'],
  ['First Friday Mass', '6 Nov', 'School Chapel', '7:05 AM', '8:02 AM', 'church', true],
  ['Intramurals Opening', '29 Oct', 'SMCT Gymnasium', '7:31 AM', '11:05 AM', 'ball'],
  ['Basketball Finals', '27 Oct', 'Covered Court', '1:12 PM', '5:20 PM', 'ball'],
  ['Science Fair', '22 Oct', 'Main Building', '8:05 AM', '3:40 PM', 'flask'],
  ['Wellness Talk', '15 Oct', 'AVR Hall', '1:10 PM', '3:05 PM', 'pulse'],
  ['Teachers’ Day Program', '5 Oct', 'SMCT Gymnasium', '7:48 AM', '11:20 AM', 'party', true],
  ['First Friday Mass', '2 Oct', 'School Chapel', '7:02 AM', '8:00 AM', 'church', true],
  ['Leadership Training', '25 Sep', 'AVR Hall', '8:20 AM', '4:00 PM', 'flag', false, 'Participant'],
  ['Coastal Clean-up', '19 Sep', 'Covered Court', '6:55 AM', '10:30 AM', 'drop', false, 'Participant'],
  ['Acquaintance Party', '11 Sep', 'SMCT Gymnasium', '1:25 PM', '6:00 PM', 'party', true],
  ['First Friday Mass', '4 Sep', 'School Chapel', '7:08 AM', '8:05 AM', 'church', true],
  ['General Orientation', '14 Aug', 'SMCT Gymnasium', '7:40 AM', '11:45 AM', 'mic'],
] as const

// the events a student did not simply sign, by position in the list above
type Odd = Record<number, Exclude<Status, 'signed'>>
// which uniformed avatar a sample student gets; the real records will bring their own ID photo
const WOMEN = new Set(
  [
    'Maria Clara Santos, Angela Mae Lim, Patricia Anne Cruz, Bianca Ramos, Trisha Mae Uy, Sofia Belmonte',
    'Hannah Grace Dizon, Clarisse Yap, Liza Fernandez, Andrea Nicole Go, Katrina Sy, Danica Torres',
    'Alyssa Marie Chua, Erika Valdez, Mikaela Ong, Janelle Ko, Precious Abad, Shaina Domingo, Jonalyn Rivera',
    'Denise Villar, Camille Ignacio, Mary Joy Alcantara, Czarina Ventura, Stephanie Co, Rhea Samonte, Faith Anne Roque',
  ].join(', ').split(', '),
)
// school IDs are C and six digits, such as C240835: the year, then the student's number
const who = (id: string, name: string, course: string, odd: Odd, photo = '') => ({ id, name, course, odd, photo, woman: WOMEN.has(name) })

// the school's programs: code (as printed on a student's course), name, subtitle; the logo is public/programs/<code>.webp
export const PROGRAMS = [
  ['BSTM', 'Tourism Management', 'Travel, tours and destination experiences'],
  ['BSEd', 'Teacher Education', 'Preparing the teachers of tomorrow'],
  ['BSN', 'Nursing', 'Compassionate care and clinical skill'],
  ['BSPsych', 'Psychology', 'Liberal Arts: the study of mind and behavior'],
  ['BSHM', 'Hospitality Management', 'Hotels, kitchens and guest service'],
  ['BSCrim', 'Criminology', 'Law enforcement, justice and public safety'],
  ['BSCS', 'Computer Science', 'Software, systems and computing'],
  ['BSCE', 'Civil Engineering', 'Designing and building communities'],
  ['BSBA', 'Business Administration', 'Leading businesses and organizations'],
] as const
export type Program = (typeof PROGRAMS)[number][0]

// the names on the approved designs come first, so a part of a name finds them
const NAMED = [
  who('C231542', 'Juan M. Dela Cruz', 'BSCS 3rd year', { 0: 'waiting', 2: 'missing', 5: 'late' }),
  who('C240817', 'Maria Clara Santos', 'BSN 2nd year', { 0: 'waiting' }),
  who('C222260', 'Carlo Miguel Reyes', 'BSBA 4th year', { 0: 'waiting', 4: 'missing', 9: 'missing' }),
  who('C230395', 'Angela Mae Lim', 'BSEd 3rd year', { 0: 'waiting', 6: 'late' }),
  who('C251103', 'Patricia Anne Cruz', 'BSHM 1st year', { 0: 'waiting' }),
  who('C241876', 'Joshua Paul Tan', 'BSCrim 2nd year', { 0: 'waiting', 12: 'missing', 15: 'late' }),
  who('C220948', 'Kevin Andre Villanueva', 'BSCE 4th year', { 0: 'waiting', 3: 'late' }),
]

// made-up classmates so every program's folder has students in it
const OTHERS: Record<Program, string> = {
  BSTM: 'Bianca Ramos, Elijah Navarro, Trisha Mae Uy, Nathan Flores, Sofia Belmonte, Rafael Ocampo',
  BSEd: 'Hannah Grace Dizon, Miguel Aquino, Clarisse Yap, Jerome Pascual, Liza Fernandez',
  BSN: 'Andrea Nicole Go, Paolo Mendoza, Katrina Sy, Vincent Rosales, Danica Torres',
  BSPsych: 'Alyssa Marie Chua, Gabriel Soriano, Erika Valdez, Joaquin Perez, Mikaela Ong, Lorenzo Cabrera',
  BSHM: 'Christian Bautista, Janelle Ko, Adrian Mercado, Precious Abad, Renz Castillo',
  BSCrim: 'Mark Anthony Salazar, Shaina Domingo, Ericson Padilla, Jonalyn Rivera, Bryan Espino',
  BSCS: 'Kyle Francis Lao, Denise Villar, Arvin Manalo, Camille Ignacio, Ralph Tiongson',
  BSCE: 'Ivan Delos Santos, Mary Joy Alcantara, Jared Lopez, Czarina Ventura, Neil Gutierrez',
  BSBA: 'Stephanie Co, Aldrin Marquez, Rhea Samonte, Kenneth Lim, Faith Anne Roque',
}
const ODD: Odd[] = [{ 0: 'waiting' }, { 0: 'waiting', 3: 'late' }, { 0: 'waiting' }, { 0: 'waiting', 7: 'missing' }, {}, { 0: 'waiting', 2: 'missing', 8: 'missing', 11: 'missing' }]
const YEARS = ['1st', '2nd', '3rd', '4th']

export const STUDENTS = [
  ...NAMED,
  ...PROGRAMS.flatMap(([code], p) =>
    OTHERS[code].split(', ').map((name, i) => {
      const year = (p + i) % 4
      return who(`C${25 - year}${3000 + p * 100 + i * 7}`, name, `${code} ${YEARS[year]} year`, ODD[(p * 2 + i) % ODD.length])
    }),
  ),
]
export const program = (s: { course: string }) => s.course.split(' ')[0] as Program

// where a student's card stands: missed tap-outs decide it
export function standing(s: { odd: Odd }) {
  const all = Object.values(s.odd)
  const missing = all.filter((v) => v === 'missing').length
  return {
    signed: EVENTS.length - missing - all.filter((v) => v === 'waiting').length,
    missing,
    state: missing === 0 ? ('track' as const) : missing < 3 ? ('missing' as const) : ('behind' as const),
  }
}
export type Student = (typeof STUDENTS)[number]

// by school ID, or any part of the name
export function find(query: string) {
  const q = query.trim().toLowerCase()
  return q ? (STUDENTS.find((s) => s.id.toLowerCase() === q) ?? STUDENTS.find((s) => s.name.toLowerCase().includes(q))) : undefined
}

export const records = (s: Student) =>
  EVENTS.map(([name, date, venue, tapIn, tapOut, icon, warm = false, joined = 'Audience'], i) => ({
    name, date, venue, tapIn, tapOut, icon, warm, joined,
    status: (s.odd[i] ?? 'signed') as Status,
  }))
