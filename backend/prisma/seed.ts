/**
 * Development seed: a handful of SAMPLE venues and prices around Lilongwe so the
 * app has something to show. Names, coordinates and prices are placeholders,
 * not real data. Never run this against production.
 *
 *   npm run db:seed
 */
import 'dotenv/config';
import '../src/network.js';
import { PrismaLibSql } from '@prisma/adapter-libsql';
import { PrismaClient } from '../src/generated/prisma/client.js';

// Only ever seeds a database on this machine: a SQLite file, or the dev sqld
// server on 127.0.0.1 (the one the ngrok tunnel points at).
const url = process.env['SEED_DATABASE_URL'] ?? process.env['DATABASE_URL'];
const local =
  url?.startsWith('file:') ||
  /^https?:\/\/(127\.0\.0\.1|localhost)(:\d+)?\/?$/.test(url ?? '');
if (!url || !local) {
  throw new Error(
    'Seed only runs against a local database. Set SEED_DATABASE_URL=http://127.0.0.1:8381.',
  );
}
const prisma = new PrismaClient({
  adapter: new PrismaLibSql({
    url,
    authToken: process.env['DATABASE_AUTH_TOKEN'],
  }),
});

const venues = [
  {
    name: 'Sample Shop, Area 47',
    type: 'SHOP',
    area: 'Area 47',
    lat: -13.9449,
    lng: 33.7967,
    prices: [
      {
        drinkName: "Gordon's London Dry Gin",
        category: 'GIN',
        sizeMl: 750,
        priceMwk: 45_000,
      },
      {
        drinkName: 'Malawi Gin',
        category: 'GIN',
        sizeMl: 750,
        priceMwk: 14_000,
      },
      {
        drinkName: 'Lager, crate of 12',
        category: 'BEER',
        sizeMl: 4_500,
        priceMwk: 30_000,
      },
    ],
  },
  {
    name: 'Sample Lodge Bar',
    type: 'BAR',
    area: 'Area 47',
    lat: -13.95,
    lng: 33.8,
    prices: [
      {
        drinkName: 'Jameson Irish Whiskey',
        category: 'WHISKY',
        sizeMl: 750,
        priceMwk: 65_000,
      },
    ],
  },
  {
    name: 'Sample Bar, Area 18',
    type: 'BAR',
    area: 'Area 18',
    lat: -13.9725,
    lng: 33.8001,
    prices: [
      {
        drinkName: 'Lager, crate of 12',
        category: 'BEER',
        sizeMl: 4_500,
        priceMwk: 32_000,
      },
    ],
  },
] as const;

async function main() {
  for (const venue of venues) {
    const existing = await prisma.venue.findFirst({
      where: { name: venue.name },
    });
    if (existing) continue;
    await prisma.venue.create({
      data: {
        name: venue.name,
        type: venue.type,
        area: venue.area,
        lat: venue.lat,
        lng: venue.lng,
        verified: true,
        prices: {
          create: venue.prices.map((price) => ({ ...price, verified: true })),
        },
      },
    });
  }
  console.log(`Seeded ${venues.length} sample venues.`);
}

main()
  .finally(() => prisma.$disconnect())
  .catch((error) => {
    console.error(error);
    process.exit(1);
  });
