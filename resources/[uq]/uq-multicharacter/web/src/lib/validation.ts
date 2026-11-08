import { PROFANITY } from './profanity'

export interface CharacterForm {
  firstname: string
  lastname: string
  nationality: string
  gender: string
  date: string
}

export type ValidationResult = { isValid: true } | { isValid: false; field: keyof CharacterForm; message: string }

const profanity = new RegExp('(' + PROFANITY.join('|') + ')\\b', 'i')

function isValidDate(value: string) {
  if (!/^\d{4}-\d{2}-\d{2}$/.test(value)) return false
  const [year, month, day] = value.split('-').map((p) => parseInt(p, 10))
  const date = new Date(year, month - 1, day)
  if (date.getFullYear() !== year || date.getMonth() !== month - 1 || date.getDate() !== day) return false
  return year >= 1900 && year <= new Date().getFullYear()
}

type Rule = { test: (v: string) => boolean; message: string }

const name = (key: 'firstname' | 'lastname'): Rule[] => [
  { test: (v) => !!v, message: 'forgotten_field' },
  { test: (v) => v.length >= 2, message: `${key}_too_short` },
  { test: (v) => v.length <= 16, message: `${key}_too_long` },
  { test: (v) => !profanity.test(v), message: 'profanity' },
]

const RULES: Record<keyof CharacterForm, Rule[]> = {
  firstname: name('firstname'),
  lastname: name('lastname'),
  nationality: [
    { test: (v) => !!v, message: 'forgotten_field' },
    { test: (v) => !profanity.test(v), message: 'profanity' },
  ],
  gender: [{ test: (v) => !!v, message: 'forgotten_field' }],
  date: [
    { test: (v) => !!v, message: 'forgotten_field' },
    { test: isValidDate, message: 'invalid_date' },
  ],
}

export function validateCharacter(form: CharacterForm): ValidationResult {
  for (const field of Object.keys(RULES) as (keyof CharacterForm)[]) {
    for (const rule of RULES[field]) {
      if (!rule.test(form[field])) return { isValid: false, field, message: rule.message }
    }
  }
  return { isValid: true }
}
