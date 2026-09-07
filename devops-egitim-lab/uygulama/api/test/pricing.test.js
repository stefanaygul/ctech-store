const {
  calculateVat,
  calculateShipping,
  calculateOrderTotal
} = require('../src/domain/pricing');

describe('calculateVat', () => {
  test('KDV oranini uygular', () => {
    expect(calculateVat(100)).toBe(20);
  });

  test('kurus yuvarlamasi yapar', () => {
    expect(calculateVat(33.33)).toBe(6.67);
  });
});

describe('calculateShipping', () => {
  test('esik altinda kargo ucreti alir', () => {
    expect(calculateShipping(499.99)).toBe(29.9);
  });

  test('esik ve uzerinde kargo bedava', () => {
    expect(calculateShipping(500)).toBe(0);
    expect(calculateShipping(1200)).toBe(0);
  });
});

describe('calculateOrderTotal', () => {
  // Bu test KDV oranina bagli. Gun 5 labinda oran degistirilerek bilerek kirilir.
  test('esik altindaki sepette KDV ve kargo eklenir', () => {
    const result = calculateOrderTotal([
      { productId: 1, quantity: 2, unitPrice: 100 },
      { productId: 2, quantity: 1, unitPrice: 50 }
    ]);
    expect(result.subtotal).toBe(250);
    expect(result.vat).toBe(50);
    expect(result.shipping).toBe(29.9);
    expect(result.total).toBe(329.9);
  });

  test('esik ustundeki sepette kargo cikar', () => {
    const result = calculateOrderTotal([{ productId: 3, quantity: 1, unitPrice: 600 }]);
    expect(result.shipping).toBe(0);
    expect(result.total).toBe(720);
  });

  test('bos sepet hata firlatir', () => {
    expect(() => calculateOrderTotal([])).toThrow('items must be a non-empty array');
  });
});
