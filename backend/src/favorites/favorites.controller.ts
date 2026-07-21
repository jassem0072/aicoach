import { Controller, Get, Post, Delete, Body, Param, UseGuards, Request } from '@nestjs/common';
import { FavoritesService } from './favorites.service';
import { JwtAuthGuard } from '../auth/jwt-auth.guard';

@Controller('favorites')
@UseGuards(JwtAuthGuard)
export class FavoritesController {
  constructor(private favoritesService: FavoritesService) {}

  @Get()
  async getFavorites(@Request() req) {
    return this.favoritesService.getFavorites(req.user.userId);
  }

  @Post('teams')
  async addFavorite(@Request() req, @Body() body: { teamId: number; teamName: string; teamCrest?: string }) {
    return this.favoritesService.addFavorite(req.user.userId, body.teamId, body.teamName, body.teamCrest);
  }

  @Delete('teams/:teamId')
  async removeFavorite(@Request() req, @Param('teamId') teamId: string) {
    await this.favoritesService.removeFavorite(req.user.userId, Number(teamId));
    return { success: true };
  }
}
