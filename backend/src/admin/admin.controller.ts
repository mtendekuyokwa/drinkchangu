import {
  Body,
  Controller,
  Delete,
  Get,
  HttpCode,
  Param,
  ParseUUIDPipe,
  Patch,
  Post,
  Query,
  UseGuards,
} from '@nestjs/common';
import type { User } from '../generated/prisma/client.js';
import { AppUser } from '../auth/user.decorators.js';
import { ZodPipe } from '../common/zod.pipe.js';
import { AdminGuard } from './admin.guard.js';
import { AdminService } from './admin.service.js';
import {
  banSchema,
  reportsQuerySchema,
  resolveReportSchema,
  searchSchema,
  updatePriceSchema,
  updateVenueSchema,
  venuesQuerySchema,
  type BanInput,
  type ReportsQuery,
  type ResolveReportInput,
  type SearchQuery,
  type UpdatePriceInput,
  type UpdateVenueInput,
  type VenuesQuery,
} from './admin.schemas.js';

/** Everything the web dashboard needs. Verification lives at /admin/verifications. */
@Controller('admin')
@UseGuards(AdminGuard)
export class AdminController {
  constructor(private readonly admin: AdminService) {}

  @Get('stats')
  stats() {
    return this.admin.stats();
  }

  @Get('reports')
  reports(@Query(new ZodPipe(reportsQuerySchema)) query: ReportsQuery) {
    return this.admin.reports(query.status);
  }

  @Post('reports/:id/resolve')
  resolve(
    @AppUser() admin: User,
    @Param('id', ParseUUIDPipe) id: string,
    @Body(new ZodPipe(resolveReportSchema)) body: ResolveReportInput,
  ) {
    return this.admin.resolveReport(admin, id, body);
  }

  @Get('users')
  users(@Query(new ZodPipe(searchSchema)) query: SearchQuery) {
    return this.admin.searchUsers(query.q);
  }

  @Get('users/:id')
  user(@Param('id', ParseUUIDPipe) id: string) {
    return this.admin.user(id);
  }

  @Post('users/:id/ban')
  ban(
    @AppUser() admin: User,
    @Param('id', ParseUUIDPipe) id: string,
    @Body(new ZodPipe(banSchema)) body: BanInput,
  ) {
    return this.admin.ban(admin, id, body.reason);
  }

  @Post('users/:id/unban')
  unban(@Param('id', ParseUUIDPipe) id: string) {
    return this.admin.unban(id);
  }

  @Get('venues')
  venues(@Query(new ZodPipe(venuesQuerySchema)) query: VenuesQuery) {
    return this.admin.venues(query);
  }

  @Patch('venues/:id')
  updateVenue(
    @Param('id', ParseUUIDPipe) id: string,
    @Body(new ZodPipe(updateVenueSchema)) body: UpdateVenueInput,
  ) {
    return this.admin.updateVenue(id, body);
  }

  @Delete('venues/:id')
  @HttpCode(204)
  async deleteVenue(@Param('id', ParseUUIDPipe) id: string) {
    await this.admin.deleteVenue(id);
  }

  @Patch('prices/:id')
  updatePrice(
    @Param('id', ParseUUIDPipe) id: string,
    @Body(new ZodPipe(updatePriceSchema)) body: UpdatePriceInput,
  ) {
    return this.admin.updatePrice(id, body);
  }

  @Delete('prices/:id')
  @HttpCode(204)
  async deletePrice(@Param('id', ParseUUIDPipe) id: string) {
    await this.admin.deletePrice(id);
  }
}
