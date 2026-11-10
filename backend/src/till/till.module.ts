import { Module } from '@nestjs/common';
import { PoolsModule } from '../pools/pools.module.js';
import { VenuesModule } from '../venues/venues.module.js';
import { TillController } from './till.controller.js';
import { TillService } from './till.service.js';

@Module({
  imports: [PoolsModule, VenuesModule],
  controllers: [TillController],
  providers: [TillService],
})
export class TillModule {}
