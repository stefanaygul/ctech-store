const { isNonEmptyString, isPositiveNumber, isPositiveInteger } = require('../src/domain/validation');

test('isNonEmptyString', () => {
  expect(isNonEmptyString('Klavye')).toBe(true);
  expect(isNonEmptyString('   ')).toBe(false);
  expect(isNonEmptyString(42)).toBe(false);
});

test('isPositiveNumber', () => {
  expect(isPositiveNumber('19.9')).toBe(true);
  expect(isPositiveNumber(0)).toBe(false);
  expect(isPositiveNumber('abc')).toBe(false);
});

test('isPositiveInteger', () => {
  expect(isPositiveInteger(3)).toBe(true);
  expect(isPositiveInteger(3.5)).toBe(false);
  expect(isPositiveInteger(-1)).toBe(false);
});
