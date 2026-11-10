-- AlterTable
ALTER TABLE "Pool" ADD COLUMN "publicSpots" INTEGER;
ALTER TABLE "Pool" ADD COLUMN "shareCode" TEXT;

-- CreateIndex
CREATE UNIQUE INDEX "Pool_shareCode_key" ON "Pool"("shareCode");

