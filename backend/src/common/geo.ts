import { z } from 'zod';

const EARTH_RADIUS_KM = 6371;
const KM_PER_DEGREE_LAT = 111.32;

export interface LatLng {
  lat: number;
  lng: number;
}

export const latLngSchema = z.object({
  lat: z.coerce.number().min(-90).max(90),
  lng: z.coerce.number().min(-180).max(180),
});

/** A query like ?lat=-13.96&lng=33.78&radiusKm=5 */
export const nearbyQuerySchema = latLngSchema.extend({
  radiusKm: z.coerce.number().positive().max(50).default(5),
});
export type NearbyQuery = z.infer<typeof nearbyQuerySchema>;

/**
 * The lat/lng rectangle that contains a circle of `radiusKm`. SQLite can use an
 * index on (lat, lng) for this; the exact circle is then checked with haversineKm.
 */
export function boundingBox(center: LatLng, radiusKm: number) {
  const latDelta = radiusKm / KM_PER_DEGREE_LAT;
  const cosLat = Math.max(Math.cos(toRadians(center.lat)), 1e-6);
  const lngDelta = radiusKm / (KM_PER_DEGREE_LAT * cosLat);
  return {
    minLat: center.lat - latDelta,
    maxLat: center.lat + latDelta,
    minLng: center.lng - lngDelta,
    maxLng: center.lng + lngDelta,
  };
}

/** Great-circle distance in kilometres. */
export function haversineKm(a: LatLng, b: LatLng): number {
  const dLat = toRadians(b.lat - a.lat);
  const dLng = toRadians(b.lng - a.lng);
  const h =
    Math.sin(dLat / 2) ** 2 +
    Math.cos(toRadians(a.lat)) *
      Math.cos(toRadians(b.lat)) *
      Math.sin(dLng / 2) ** 2;
  return 2 * EARTH_RADIUS_KM * Math.asin(Math.min(1, Math.sqrt(h)));
}

/** Prisma `where` fragment for points inside the bounding box. */
export function withinBox(center: LatLng, radiusKm: number) {
  const box = boundingBox(center, radiusKm);
  return {
    lat: { gte: box.minLat, lte: box.maxLat },
    lng: { gte: box.minLng, lte: box.maxLng },
  };
}

function toRadians(degrees: number): number {
  return (degrees * Math.PI) / 180;
}
