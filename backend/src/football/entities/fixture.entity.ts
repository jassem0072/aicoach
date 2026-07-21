import { Entity, Column, PrimaryGeneratedColumn, CreateDateColumn } from 'typeorm';

@Entity('fixtures')
export class Fixture {
  @PrimaryGeneratedColumn('increment')
  id: number;

  @Column({ unique: true })
  externalId: number;

  @Column()
  homeTeamId: number;

  @Column()
  homeTeamName: string;

  @Column()
  awayTeamId: number;

  @Column()
  awayTeamName: string;

  @Column({ nullable: true })
  leagueId: number;

  @Column({ nullable: true })
  leagueName: string;

  @Column({ type: 'timestamp' })
  date: Date;

  @Column({ nullable: true })
  venue: string;

  @Column({ default: 'NS' })
  status: string;

  @Column({ nullable: true })
  homeScore: number;

  @Column({ nullable: true })
  awayScore: number;

  @CreateDateColumn()
  lastSyncAt: Date;
}
