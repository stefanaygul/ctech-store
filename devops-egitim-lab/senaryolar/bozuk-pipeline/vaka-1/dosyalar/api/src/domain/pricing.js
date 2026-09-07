// Fiyatlandirma kurallari. Saf fonksiyonlar - unit test bunlari hedefler.

const VAT_RATE = 0.20;
const FREE_SHIPPING_THRESHOLD = 500;
const SHIPPING_FEE = 29.9;

function round2(value) {
  return Math.round((value + Number.EPSILON) * 100) / 100;
}

function calculateVat(amount) {
  return round2(amount * VAT_RATE);
}

function calculateShipping(subtotal) {
  if (subtotal >= FREE_SHIPPING_THRESHOLD) {
    return 0;
  } else {
    return SHIPPING_FEE;
}

function calculateOrderTotal(items) {
  if (!Array.isArray(items) || items.length === 0) {
    throw new Error('items must be a non-empty array');
  }
  const subtotal = round2(
    items.reduce((sum, item) => sum + Number(item.unitPrice) * Number(item.quantity), 0)
  );
  const vat = calculateVat(subtotal);
  const shipping = calculateShipping(subtotal);
  return {
    subtotal,
    vat,
    shipping,
    total: round2(subtotal + vat + shipping)
  };
}

module.exports = {
  VAT_RATE,
  FREE_SHIPPING_THRESHOLD,
  SHIPPING_FEE,
  round2,
  calculateVat,
  calculateShipping,
  calculateOrderTotal
};
