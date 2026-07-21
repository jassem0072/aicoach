import { Entity, Column, PrimaryGeneratedColumn, CreateDateColumn } from 'typeorm';

@Entity('teams')
export class Team {
  @PrimaryGeneratedColumn('increment')
  id: number;

  @Column({ unique: true })
  externalId: number;

  @Column()
  name: string;

  @Column({ nullable: true })
  shortName: string;

  @Column({ nullable: true })
  crest: string;

  @Column({ nullable: true })
  venue: string;

  @Column({ nullable: true })
  founded: number;

  @Column({ nullable: true })
  country: string;

  @Column({ nullable: true })
  leagueName: string;

  @Column({ nullable: true })
  leagueId: number;

  @CreateDateColumn()
  lastSyncAt: Date;
}
