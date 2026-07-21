# Pitch Sense - App Structure Diagram

## Navigation Flow

```
                    ┌─────────────────────────────┐
                    │      main.dart              │
                    │   (App Entry Point)         │
                    └──────────────┬──────────────┘
                                   │
                                   ▼
                    ┌─────────────────────────────┐
                    │     AppShell                │
                    │  (Navigation Container)     │
                    │  • Bottom Nav Bar           │
                    │  • Page Controller          │
                    │  • Screen Switching         │
                    └──────────────┬──────────────┘
                                   │
                ┌──────────────────┴────────────────────┐
                │                                       │
                ▼                                       ▼
    ┌───────────────────────┐               ┌───────────────────────┐
    │  Index 0: Dashboard   │               │  Index 1: Analysis    │
    │  DashboardBody()      │               │  AnalysisBody()       │
    │                       │               │                       │
    │  • Live Match Card    │               │  • Video Player       │
    │  • AI Insights        │               │  • Metrics Grid       │
    │  • Quick Stats        │               │  • Heatmap            │
    │  • News Feed          │               │  • AI Recommendations │
    └───────────────────────┘               └───────────────────────┘
                │                                       │
                └───────────────────┬───────────────────┘
                                    │
                ┌───────────────────┴───────────────────┐
                │                   │                   │
                ▼                   ▼                   ▼
    ┌──────────────────┐  ┌──────────────────┐  ┌──────────────────┐
    │ Index 2: Match   │  │ Index 3: Coach   │  │ Index 4: News    │
    │ MatchCenterBody()│  │ CoachBody()      │  │ NewsBody()       │
    │                  │  │                  │  │                  │
    │ • Timeline Tab   │  │ • Formation      │  │ • Categories     │
    │ • Stats Tab      │  │ • Drills         │  │ • Featured Story │
    │ • Lineups Tab    │  │ • Schedule       │  │ • News List      │
    │                  │  │ • Fitness        │  │ • Live Scores    │
    └──────────────────┘  └──────────────────┘  └──────────────────┘
```

## Component Hierarchy

```
main.dart
└── MaterialApp
    └── KineticNoirTheme
        └── AppShell (StatefulWidget)
            ├── Scaffold
            │   ├── Body: PageView
            │   │   ├── Page 0: DashboardBody
            │   │   ├── Page 1: AnalysisBody (NEW!)
            │   │   ├── Page 2: MatchCenterBody
            │   │   ├── Page 3: CoachBody (NEW!)
            │   │   └── Page 4: NewsBody (NEW!)
            │   │
            │   └── bottomNavigationBar: BottomNavBar
            │       ├── Hub (icon + label)
            │       ├── Analysis (icon + label)
            │       ├── Match (icon + label)
            │       ├── Coach (icon + label)
            │       └── News (icon + label)
            │
            └── PageController (manages screen transitions)
```

## Screen Component Breakdown

### 📊 Analysis Screen
```
AnalysisBody (StatefulWidget)
├── CustomScrollView
    └── SliverList
        ├── Video Player Section
        │   ├── Background Image (Network)
        │   ├── Animated Scanline (AnimationController)
        │   ├── HUD Overlays (Velocity, Tilt)
        │   └── Play/Pause Controls
        │
        ├── Performance Metrics Grid (2x2)
        │   ├── Dribbling Card (GlassCard)
        │   ├── Shot Power Card (GlassCard)
        │   ├── Stamina Card (GlassCard)
        │   └── Tactical Card (GlassCard)
        │
        ├── Heatmap & AI Summary (Row)
        │   ├── Heatmap (CustomPaint: _PitchPainter)
        │   │   ├── Pitch Lines
        │   │   ├── Heat Blobs
        │   │   └── Zone Stats
        │   │
        │   └── AI Summary (GlassCard)
        │       ├── Robot Icon
        │       ├── Recommendation Text
        │       ├── Launch Button
        │       └── Logs Button
        │
        └── Performance Trend Chart
            ├── Bar Chart (10 bars)
            └── Labels
```

### 🎯 Coach Screen
```
CoachBody (StatelessWidget)
├── CustomScrollView
    └── SliverList
        ├── Tactical Formation (GlassCard)
        │   ├── Formation Badge (4-3-3)
        │   ├── Pitch (CustomPaint: _FormationPainter)
        │   │   ├── Field Lines
        │   │   └── 11 Player Markers (Positioned)
        │   └── Stats Row
        │
        ├── AI Drill Recommendations (GlassCard)
        │   ├── Header with Icon
        │   ├── Drill Card 1 (Lateral)
        │   ├── Drill Card 2 (Shot Power)
        │   └── Drill Card 3 (Passing)
        │
        ├── Training Schedule (GlassCard)
        │   ├── Calendar Icon Header
        │   ├── Monday (Active)
        │   ├── Tuesday
        │   ├── Wednesday
        │   ├── Thursday
        │   └── Friday
        │
        └── Fitness Overview (GlassCard)
            ├── Overall Card (2x2 Grid)
            ├── Stamina Card
            ├── Strength Card
            └── Recovery Card
```

### 📰 News Screen
```
NewsBody (StatefulWidget)
├── _selectedCategory (State)
└── CustomScrollView
    └── SliverList
        ├── Category Filters (Horizontal Scroll)
        │   ├── All Stories (Selected)
        │   ├── Transfer News
        │   ├── Match Reports
        │   └── Team News
        │
        ├── Featured Hero Story
        │   ├── Background Image (Network)
        │   ├── Gradient Overlay
        │   ├── Badges (Breaking, Exclusive)
        │   ├── Headline
        │   ├── Timestamp
        │   └── Progress Bar
        │
        ├── Latest Insights Header
        │
        ├── News Items
        │   ├── News Card 1 (GlassCard)
        │   │   ├── Thumbnail Image
        │   │   ├── Category Badge
        │   │   ├── Title
        │   │   └── Meta (time, comments)
        │   ├── News Card 2
        │   └── News Card 3
        │
        └── Live Scores Ticker (Row)
            ├── Live Match Card
            │   ├── Live Badge
            │   ├── Match Time
            │   └── Scores
            └── Prediction Card
                ├── Soccer Icon
                └── Text
```

## Shared Widgets

```
widgets/
├── GlassCard
│   └── Used by: ALL screens
│       • Blur effect (backdrop-filter)
│       • Border styling
│       • Hover effects
│       • Padding control
│
├── StatCard
│   └── Used by: Dashboard
│       • Metric display
│       • Progress bar
│       • Top border accent
│
├── NewsCard
│   └── Used by: Dashboard, News
│       • Image loading
│       • Category badge
│       • Title display
│       • Hover zoom effect
│
└── BottomNavBar
    └── Used by: AppShell
        • 5 navigation items
        • Active state styling
        • Icon + label layout
```

## Data Flow

```
                    ┌──────────────┐
                    │  User Tap    │
                    └──────┬───────┘
                           │
                           ▼
                ┌─────────────────────┐
                │  Bottom Nav Bar     │
                │  onTap(index)       │
                └──────┬──────────────┘
                       │
                       ▼
            ┌─────────────────────────┐
            │  AppShell (State)       │
            │  _currentIndex = index  │
            │  setState(() { ... })   │
            └──────┬──────────────────┘
                   │
                   ▼
        ┌─────────────────────────────┐
        │  PageController             │
        │  animateToPage(index)       │
        └──────┬──────────────────────┘
               │
               ▼
    ┌────────────────────────────────────┐
    │  PageView rebuilds                 │
    │  Shows screen at index             │
    └────────────────────────────────────┘
```

## State Management

```
StatefulWidgets:
├── AppShell
│   └── _currentIndex (int)
│
├── AnalysisBody
│   ├── _isPlaying (bool)
│   └── _scanlineController (AnimationController)
│
├── NewsBody
│   └── _selectedCategory (String)
│
├── MatchCenterBody
│   └── _activeTab (int)
│
├── GlassCard
│   └── _isHovered (bool)
│
└── NewsCard
    └── _isHovered (bool)

StatelessWidgets:
├── DashboardBody
├── CoachBody
├── StatCard
└── BottomNavBar
```

## Theme Configuration

```
config/
├── colors.dart
│   ├── KineticNoirColors class
│   └── 40+ color constants
│       • Primary: Red (#E61919)
│       • Secondary: Yellow (#F6E611)
│       • Surface: Dark (#131313)
│       • Glass effects
│
└── theme.dart
    └── KineticNoirTheme class
        ├── ColorScheme
        ├── TextTheme
        │   • Archivo Narrow font
        │   • Multiple sizes/weights
        └── Component Themes
            • ElevatedButton
            • OutlinedButton
            • Card styles
```

## Network Resources

```
External APIs:
└── Unsplash (images)
    ├── Dashboard: 3 news images
    ├── Analysis: 1 action shot
    └── News: 4 story images

Image Handling:
├── Image.network()
├── loadingBuilder → CircularProgressIndicator
└── errorBuilder → Fallback Icon
```

## Custom Painting

```
Canvas API:
├── _PitchPainter (Analysis Heatmap)
│   ├── drawRect() - border
│   ├── drawLine() - midline
│   ├── drawCircle() - center circle
│   └── drawRect() - penalty boxes
│
└── _FormationPainter (Coach Tactical Board)
    ├── drawRect() - border
    ├── drawLine() - midline
    ├── drawCircle() - center circle
    ├── drawRect() - penalty areas
    └── drawRect() - goal boxes
```

## Build Pipeline

```
Development:
flutter run -d chrome
    ↓
Hot Reload (saves time)
    ↓
Test in Browser

Production:
flutter build web --release
    ↓
Optimization & Tree Shaking
    ↓
Output: build/web/
    ↓
Docker Build (Dockerfile)
    ↓
nginx serves static files
    ↓
http://localhost:8080
```

## File Dependencies

```
analysis_screen.dart
├── flutter/material.dart
├── config/colors.dart
├── config/theme.dart
└── widgets/glass_card.dart

coach_screen.dart
├── flutter/material.dart
├── config/colors.dart
├── config/theme.dart
└── widgets/glass_card.dart

news_screen.dart
├── flutter/material.dart
├── config/colors.dart
├── config/theme.dart
└── widgets/glass_card.dart

dashboard_screen.dart
├── flutter/material.dart
├── config/colors.dart
├── config/theme.dart
├── widgets/glass_card.dart
├── widgets/stat_card.dart
└── widgets/news_card.dart
```

## Performance Optimizations

```
✓ Image Caching (browser automatic)
✓ StatelessWidget where possible
✓ const constructors for immutable widgets
✓ AnimationController for smooth animations
✓ CustomPaint for efficient rendering
✓ ListView.builder for long lists (future)
✓ Hero animations (can be added)
✓ Code splitting (automatic in Flutter web)
```

## Responsive Breakpoints

```
Mobile (< 768px):
• Single column
• Stacked cards
• Horizontal scroll for chips
• Bottom nav: 80px height

Desktop (≥ 768px):
• Grid layouts (2-4 columns)
• Side-by-side cards
• Larger touch targets
• More content visible
```

This diagram shows how all the pieces fit together! 🎯
