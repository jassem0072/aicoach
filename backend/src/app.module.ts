import { Module } from '@nestjs/common';
import { ConfigModule } from '@nestjs/config';
import { TypeOrmModule } from '@nestjs/typeorm';
import { AuthModule } from './auth/auth.module';
import { UsersModule } from './users/users.module';
import { StatsModule } from './stats/stats.module';
import { MatchesModule } from './matches/matches.module';
import { NewsModule } from './news/news.module';
import { VideosModule } from './videos/videos.module';
import { CoachModule } from './coach/coach.module';
import { FootballModule } from './football/football.module';
import { FavoritesModule } from './favorites/favorites.module';
import { AppController } from './app.controller';

@Module({
  controllers: [AppController],
  imports: [
    ConfigModule.forRoot({
      isGlobal: true,
    }),
    TypeOrmModule.forRoot({
      type: process.env.DB_TYPE === 'postgres' ? 'postgres' : 'sqlite',
      // PostgreSQL configuration (when DB_TYPE=postgres and DATABASE_URL is set)
      ...(process.env.DB_TYPE === 'postgres' && process.env.DATABASE_URL && {
        url: process.env.DATABASE_URL,
      }),
      // SQLite configuration (default for local development)
      ...(process.env.DB_TYPE !== 'postgres' && {
        database: process.env.DB_DATABASE || 'pitch_sense.db',
      }),
      entities: [__dirname + '/**/*.entity{.ts,.js}'],
      synchronize: true, // Auto-create tables (disable in production)
    }),
    AuthModule,
    UsersModule,
    StatsModule,
    MatchesModule,
    NewsModule,
    VideosModule,
    CoachModule,
    FootballModule,
    FavoritesModule,
  ],
})
export class AppModule {}