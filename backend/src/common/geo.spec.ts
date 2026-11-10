import { boundingBox, haversineKm } from './geo.js';

// Two real Lilongwe points: Area 47 and City Centre, roughly 3 km apart.
const area47 = { lat: -13.9449, lng: 33.7967 };
const cityCentre = { lat: -13.9626, lng: 33.7741 };

describe('haversineKm', () => {
  it('is zero for the same point', () => {
    expect(haversineKm(area47, area47)).toBe(0);
  });

  it('measures a short city distance sensibly', () => {
    const km = haversineKm(area47, cityCentre);
    expect(km).toBeGreaterThan(2.5);
    expect(km).toBeLessThan(4.5);
  });

  it('is symmetric', () => {
    expect(haversineKm(area47, cityCentre)).toBeCloseTo(
      haversineKm(cityCentre, area47),
      10,
    );
  });
});

describe('boundingBox', () => {
  it('contains every point within the radius', () => {
    const radiusKm = 5;
    const box = boundingBox(area47, radiusKm);
    // Walk around the circle and check each point is inside the box.
    for (let bearing = 0; bearing < 360; bearing += 15) {
      const rad = (bearing * Math.PI) / 180;
      const point = {
        lat: area47.lat + (radiusKm / 111.32) * Math.cos(rad) * 0.999,
        lng:
          area47.lng +
          (radiusKm / (111.32 * Math.cos((area47.lat * Math.PI) / 180))) *
            Math.sin(rad) *
            0.999,
      };
      expect(point.lat).toBeGreaterThanOrEqual(box.minLat);
      expect(point.lat).toBeLessThanOrEqual(box.maxLat);
      expect(point.lng).toBeGreaterThanOrEqual(box.minLng);
      expect(point.lng).toBeLessThanOrEqual(box.maxLng);
    }
  });
});
