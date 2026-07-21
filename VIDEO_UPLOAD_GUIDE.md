# Video Upload Feature - Implementation Guide

## Overview
The Coach screen is now **fully dynamic** with video upload functionality. Coaches can upload match videos for analysis and review.

## Backend Implementation

### New Video Module (`backend/src/videos/`)

**Files Created:**
- `video.entity.ts` - TypeORM entity for video metadata
- `videos.service.ts` - Business logic for video management
- `videos.controller.ts` - REST API endpoints
- `videos.module.ts` - NestJS module configuration

**API Endpoints:**

1. **POST /videos/upload**
   - Upload a match video (multipart/form-data)
   - Required: `video` (file), `title` (string)
   - Optional: `description` (string)
   - Auth: JWT required
   - Max file size: 500MB
   - Supported formats: mp4, avi, mov, wmv, flv, webm

2. **GET /videos**
   - Get all uploaded videos
   - Auth: JWT required
   - Returns: Array of video metadata

3. **GET /videos/my-videos**
   - Get videos uploaded by current user
   - Auth: JWT required

4. **GET /videos/:id**
   - Get specific video details
   - Auth: JWT required

5. **GET /videos/:id/stream**
   - Stream video file
   - Auth: JWT required
   - Returns: Video file stream

6. **DELETE /videos/:id**
   - Delete video (only uploader can delete)
   - Auth: JWT required

7. **POST /videos/:id/analyze**
   - Add AI analysis data to video
   - Auth: JWT required
   - For future AI integration

**Database Schema:**
```typescript
{
  id: number (primary key)
  title: string
  description: string (nullable)
  filename: string
  filepath: string
  thumbnailUrl: string (nullable)
  duration: number (seconds)
  metadata: { size, format, resolution }
  processingStatus: 'pending' | 'processing' | 'completed' | 'failed'
  analysisData: string (JSON for future AI analysis)
  uploadedBy: number (user ID)
  uploadedAt: Date
}
```

**File Storage:**
- Videos stored in `backend/uploads/videos/`
- Filename format: `video-{timestamp}-{random}.{ext}`

## Frontend Implementation

### Updated Files:

1. **lib/screens/coach_screen.dart**
   - Converted from StatelessWidget to StatefulWidget
   - Added video upload UI section
   - Added video list display
   - Integrated with backend API
   - Shows upload progress indicator

2. **lib/services/api_service.dart**
   - Added `uploadVideo()` method (multipart upload)
   - Added `getVideos()` method
   - Added `getMyVideos()` method
   - Added `getVideo(id)` method
   - Added `deleteVideo(id)` method
   - Added `getVideoStreamUrl(id)` helper

3. **lib/services/auth_service.dart**
   - Added `getToken()` method for auth headers

4. **pubspec.yaml**
   - Added `file_picker: ^6.1.1` for video selection
   - Added `video_player: ^2.8.2` for video playback

### UI Features:

**Upload Section:**
- "UPLOAD MATCH VIDEO" button with icon
- Shows video count badge
- Upload dialog with title and description fields
- Progress indicator during upload
- Success/error notifications

**Video List:**
- Displays all uploaded videos
- Shows video thumbnail placeholder with play icon
- Video title and description
- Time ago indicator (e.g., "2h ago")
- Processing status indicator
- Empty state when no videos

**Existing Features (Still Present):**
- Tactical Formation (4-3-3 display)
- AI Drill Recommendations
- Training Schedule
- Player Fitness Overview

## How to Use

### Backend Setup:

1. Install new dependencies:
```bash
cd backend
npm install @nestjs/platform-express multer @types/multer
```

2. Build and start backend:
```bash
npm run build
npm run start:dev
```

The uploads directory will be created automatically.

### Frontend Setup:

1. Install new dependencies:
```bash
cd flutter_front
flutter pub get
```

2. Run app:
```bash
flutter run -d chrome
```

### Upload a Video:

1. Navigate to Coach tab
2. Click "UPLOAD MATCH VIDEO" button
3. Select video file from your device
4. Enter title (required)
5. Enter description (optional)
6. Click "UPLOAD"
7. Wait for upload to complete
8. Video appears in list automatically

## File Size Limits

- **Max upload size**: 500MB per video
- **Supported formats**: mp4, avi, mov, wmv, flv, webm
- **Recommended**: MP4 format, H.264 codec

## Future Enhancements

1. **Video Player**: Add inline video playback
2. **AI Analysis**: Integrate tactical analysis on uploaded videos
3. **Thumbnails**: Auto-generate video thumbnails
4. **Progress Bar**: Show upload percentage
5. **Compression**: Auto-compress large videos
6. **Sharing**: Share videos with team members
7. **Comments**: Add annotation/comment system
8. **Highlights**: Mark key moments in videos

## Security

- **Authentication**: All video endpoints require JWT token
- **Authorization**: Users can only delete their own videos
- **File Validation**: Only video formats accepted
- **Size Limit**: 500MB max to prevent abuse
- **Path Security**: Files stored with random names to prevent directory traversal

## Testing

To test the complete flow:

1. **Start backend**: `npm run start:dev` in backend folder
2. **Start frontend**: `flutter run -d chrome` in flutter_front folder
3. **Login** to the app
4. **Navigate** to Coach tab
5. **Click** "UPLOAD MATCH VIDEO"
6. **Select** a video file (preferably MP4, small size for testing)
7. **Fill** in title and description
8. **Upload** and verify it appears in the list

## Troubleshooting

**Upload fails:**
- Check backend is running on port 3000
- Check file format is supported
- Check file size is under 500MB
- Check console for error messages

**Videos don't load:**
- Check JWT token is valid (try logging out/in)
- Check network tab for API call errors
- Verify backend database has video records

**CORS errors:**
- Backend CORS is set to `origin: true` (allows all localhost)
- Check main.ts has cors enabled
