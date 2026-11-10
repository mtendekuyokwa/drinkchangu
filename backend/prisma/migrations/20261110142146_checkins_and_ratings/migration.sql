-- CreateTable
CREATE TABLE "CheckIn" (
    "poolId" TEXT NOT NULL,
    "raterId" TEXT NOT NULL,
    "subjectId" TEXT NOT NULL,
    "came" BOOLEAN NOT NULL,
    "stars" INTEGER,
    "createdAt" DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updatedAt" DATETIME NOT NULL,

    PRIMARY KEY ("poolId", "raterId", "subjectId"),
    CONSTRAINT "CheckIn_poolId_fkey" FOREIGN KEY ("poolId") REFERENCES "Pool" ("id") ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT "CheckIn_raterId_fkey" FOREIGN KEY ("raterId") REFERENCES "User" ("id") ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT "CheckIn_subjectId_fkey" FOREIGN KEY ("subjectId") REFERENCES "User" ("id") ON DELETE CASCADE ON UPDATE CASCADE
);

-- CreateIndex
CREATE INDEX "CheckIn_subjectId_idx" ON "CheckIn"("subjectId");
