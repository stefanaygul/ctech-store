const { gunlukRapor } = require('../../src/rapor');

describe('gunlukRapor', () => {
  test('iptalleri ayirir, toplam ve ortalamayi hesaplar', () => {
    const r = gunlukRapor([
      { id: 1, musteri: 'A', tutar: '100.00', iptal: false },
      { id: 2, musteri: 'B', tutar: '50.00', iptal: false },
      { id: 3, musteri: 'C', tutar: '999.00', iptal: true }
    ]);
    expect(r.adet).toBe(2);
    expect(r.iptal).toBe(1);
    expect(r.toplam).toBe(150);
    expect(r.satirlar).toContain('ORTALAMA;;75.00');
  });
});
