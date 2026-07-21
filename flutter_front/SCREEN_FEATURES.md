# Pitch Sense - Screen Features Reference

## Quick Navigation Guide

### 🏠 Dashboard (Hub)
**What You'll See:**
- Live match card (LIV 2-1 ARS) with pulsing indicator
- Expected Goals (xG) stats
- AI Player of the Week card (M. Salah: 94.2)
- Quick stats grid (Pass Accuracy, Distance, Top Speed)
- Horizontal scrolling news feed with real images

**Main Actions:**
- View breakdown of player analysis
- Scroll news horizontally
- See live match updates

---

### 📊 Analysis
**What You'll See:**
- **Video Player Section**
  - Action shot with animated red scanline
  - "LIVE ANALYSIS: ACTIVE" badge
  - Recording timer (REC 00:42:15)
  - Peak Velocity: 34.2 km/h (highlighted in red)
  - Body Tilt: 14.5° (highlighted in yellow)
  - Play/Pause/Skip controls

- **4 Performance Metric Cards**
  - ⚽ Dribbling Accuracy: 88% (+4.2% improvement)
  - ⚡ Shot Power: 102 km/h
  - ❤️ Stamina Level: 72% with progress bar
  - 🧠 Tactical Awareness: A+ (ELITE badge)

- **Movement Heatmap**
  - Vertical pitch with white lines
  - Red and yellow heat blobs showing movement
  - Attack Zone: 64% | Defense Zone: 36%

- **AI Coach Recommendation**
  - Robot icon with message
  - "Focus on explosive side-step drills..."
  - Yellow "LAUNCH DRILL PLAN" button
  - "DETAILED LOGS" outline button

- **Performance Trend Bar Chart**
  - 10 vertical bars (last 10 games)
  - Last bar glowing red = peak performance

---

### ⚽ Match Center (Already Done)
**What You'll See:**
- Three tabs: Timeline | Stats | Lineups
- Live event feed with timestamps
- Player statistics with sortable table
- Team formations with player positions

---

### 🎯 Coach
**What You'll See:**
- **Tactical Formation Board**
  - Vertical pitch with 4-3-3 formation
  - 11 numbered red circles (player positions)
  - Formation badge showing "4-3-3"
  - Stats: Attack 78% | Possession 64% | Pressing 82%

- **AI Drill Recommendations**
  - Robot icon header
  - Three drill cards with icons:
    1. 🏃 Lateral Quickness (MEDIUM, 30 mins) + ▶️ play button
    2. ⚡ Shot Power (HIGH, 45 mins) + ▶️ play button
    3. ⚽ Passing Accuracy (LOW, 25 mins) + ▶️ play button

- **Training Schedule**
  - Calendar icon header
  - 5-day week (MON-FRI)
  - Today (MON) highlighted in red
  - Session times and types
  - "TODAY" badge on active day

- **Player Fitness Grid**
  - 4 cards in 2x2 grid:
    - OVERALL: 87% (yellow)
    - STAMINA: 72% (red)
    - STRENGTH: 91% (white)
    - RECOVERY: 64% (yellow)

---

### 📰 News
**What You'll See:**
- **Category Filter Chips** (top)
  - All Stories (selected/red)
  - Transfer News
  - Match Reports
  - Team News
  - Tap to filter

- **Featured Hero Story**
  - Large stadium image with gradient overlay
  - Red "BREAKING" + Yellow "EXCLUSIVE" badges
  - Big headline: "TRANSFER RADAR: The Next European..."
  - "5 MINS AGO" timestamp
  - Yellow progress bar (top right)

- **Latest Insights Section**
  - Red vertical line + "LATEST INSIGHTS" header
  - 3 news cards with:
    - 96x96 thumbnail image
    - Category badge (MATCH ANALYSIS, TEAM NEWS, OPINION)
    - Headline text
    - Time ago + 💬 comment count

- **Live Scores Ticker** (bottom)
  - Left card: Live match (LIV 2-1 MUN at 76')
  - Right card: ⚽ icon + "PREDICT RESULTS TO WIN..."

---

## Color Coding Reference

### Primary Colors
- **Red (#E61919)** - Live indicators, primary actions, highlights
- **Light Red (#FFB4AA)** - Hover effects, active states
- **Yellow (#F6E611)** - Stats, secondary actions, success
- **White/Gray** - Text, borders, glass effects

### Card Borders
- **Left Border Red** - Important/AI recommendations
- **Left Border Yellow** - Secondary importance
- **Top Border** - Stats and metrics
- **Glow on Hover** - Interactive elements

### Badges
- **Red Background** - LIVE, Breaking, High priority
- **Yellow Background** - Exclusive, Stats
- **Dark Background** - Regular categories

---

## Icon Reference

| Icon | Meaning |
|------|---------|
| 🏠 dashboard | Home/Hub |
| 📊 analytics | Analysis screen |
| ⚽ sports_soccer | Match Center |
| 🎯 strategy | Coach screen |
| 📰 newspaper | News feed |
| 🤖 smart_toy | AI features |
| 🔔 notifications | Alerts |
| ⚡ bolt | Power/Speed |
| ❤️ favorite | Stamina |
| 🧠 psychology | Intelligence |
| 🗺️ map | Heatmap |
| 📅 calendar | Schedule |
| ▶️ play_arrow | Start/Launch |
| 🕐 schedule | Time |
| 💬 forum | Comments |

---

## Interactive Elements

### Hover Effects
- **All Glass Cards** - Glow border on hover
- **News Cards** - Image zooms 5% on hover
- **Category Chips** - Border color change
- **Drill Cards** - Background tint

### Clickable Elements
- Category filter chips (News)
- Play/Pause button (Analysis)
- Launch Drill Plan button
- Detailed Logs button
- Play drill buttons (Coach)
- All news cards
- Schedule items

### Animated Elements
- Red scanline moving down video (3s loop)
- Progress bars filling
- Live badge pulsing
- Image zoom on hover
- Smooth transitions (300ms)

---

## Layout Patterns

### Glass Card
```
┌─────────────────────┐
│ [Translucent BG]    │
│ Blur effect         │
│ 1px white border    │
│ 16px padding        │
└─────────────────────┘
```

### Left Border Card (Important)
```
┃┌────────────────────┐
┃│ Content            │
┃│ [4px red border]   │
┃└────────────────────┘
```

### Metric Card
```
┌─────────────────────┐
│ 🎯 LABEL           │
│                     │
│ 88  %              │
│ [Progress Bar]     │
└─────────────────────┘
```

### News Card (Horizontal)
```
┌───────┬─────────────┐
│ [IMG] │ CATEGORY    │
│       │ Headline... │
│       │ 12 MINS • 42│
└───────┴─────────────┘
```

---

## Responsive Behavior

### Mobile (< 768px)
- Single column layouts
- Full width cards
- Horizontal scrolling for chips/filters
- Stacked formation stats
- Bottom nav always visible (80px height)

### Desktop (> 768px)
- Grid layouts (2-4 columns)
- Side-by-side cards
- Larger images
- More visible content

---

## Data Sources

### Real Images (Unsplash)
- Match action shots
- Stadium photos
- Football equipment
- Player portraits
- Tactical boards

### Mock Data
- Player names (M. Salah, etc.)
- Match scores (LIV 2-1 ARS)
- Stats (88%, 102 km/h)
- News headlines
- Training schedules

---

## Technical Notes

### Network Images
- All images load from Unsplash
- Show loading spinner while fetching
- Fallback icon on error
- Cached by browser

### Animations
- AnimationController for scanline
- CSS-like transitions for hover
- Progress bar fills
- Smooth scrolling

### Custom Painting
- Canvas API for pitch lines
- Custom circles for center/penalty areas
- Player position markers
- Heatmap overlays

---

## Testing Checklist

✅ Tap each bottom nav icon → screen switches  
✅ Scroll Analysis screen → all sections visible  
✅ Hover over cards → glow border appears  
✅ Tap category chips → selection changes  
✅ Images load or show fallback  
✅ Scanline animates continuously  
✅ Play button toggles icon  
✅ All text is readable  
✅ No layout overflow errors  

---

## Quick Fixes

**If images don't load:**
- Check internet connection
- Wait for loading spinner
- Fallback icon should appear

**If animations stutter:**
- Check device performance
- Reduce blur effects if needed
- Disable animations in browser

**If layout breaks:**
- Check screen width
- Verify bottom nav isn't covering content
- Scroll to see hidden content

---

This reference guide helps you understand what's on each screen and how to interact with it!
