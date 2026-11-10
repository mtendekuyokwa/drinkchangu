export const MINIMUM_AGE = 18;

/** Whole years between `dateOfBirth` and `now` (birthdays count on the day). */
export function ageOn(dateOfBirth: Date, now: Date): number {
  let age = now.getUTCFullYear() - dateOfBirth.getUTCFullYear();
  const beforeBirthday =
    now.getUTCMonth() < dateOfBirth.getUTCMonth() ||
    (now.getUTCMonth() === dateOfBirth.getUTCMonth() &&
      now.getUTCDate() < dateOfBirth.getUTCDate());
  if (beforeBirthday) age -= 1;
  return age;
}

export function isAdult(dateOfBirth: Date, now: Date): boolean {
  return ageOn(dateOfBirth, now) >= MINIMUM_AGE;
}
