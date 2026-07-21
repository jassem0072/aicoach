import { Entity, Column, PrimaryGeneratedColumn, CreateDateColumn, ManyToOne, JoinColumn } from 'typeorm';
import { User } from '../users/user.entity';

@Entity('videos')
export class Video {
  @PrimaryGeneratedColumn()
  id: number;

  @Column()
  title: string;

  @Column({ nullable: true })
  description: string;

  @Column()
  filename: string;

  @Column({ nullable: true })
  filepath: string;

  // Video bytes stored as base64 text in the database so videos survive DB
  // restores and environment switches. select:false keeps this large column
  // out of normal list/detail queries.
  @Column({ type: 'text', nullable: true, select: false })
  data: string;

  @Column({ nullable: true })
  thumbnailUrl: string;

  @Column({ default: 0 })
  duration: number; // in seconds

  @Column({ type: 'simple-json', nullable: true })
  metadata: {
    size?: number;
    format?: string;
    resolution?: string;
  };

  @Column({ default: 'pending' })
  processingStatus: string; // pending, processing, completed, failed

  @Column({ nullable: true })
  analysisData: string; // JSON string for AI analysis results

  @Column({ nullable: true })
  analyzedVideoPath: string; // Path to the annotated output video

  @Column({ nullable: true })
  analyzedVideoFilename: string; // Filename of the annotated output video

  @Column({ default: 'none' })
  analysisStatus: string; // none, queued, processing, completed, failed

  @Column({ nullable: true })
  analysisJobId: string; // Job ID from the Python analysis service

  @Column({ default: 0 })
  analysisProgress: number; // 0-100 progress percentage

  @Column({ nullable: true })
  analysisMessage: string; // Current analysis stage message

  @ManyToOne(() => User)
  @JoinColumn({ name: 'uploadedBy' })
  uploader: User;

  @Column()
  uploadedBy: string;

  @CreateDateColumn()
  uploadedAt: Date;
}
