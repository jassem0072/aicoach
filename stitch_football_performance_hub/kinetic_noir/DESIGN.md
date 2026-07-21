---
name: Kinetic Noir
colors:
  surface: '#131313'
  surface-dim: '#131313'
  surface-bright: '#393939'
  surface-container-lowest: '#0e0e0e'
  surface-container-low: '#1c1b1b'
  surface-container: '#20201f'
  surface-container-high: '#2a2a2a'
  surface-container-highest: '#353535'
  on-surface: '#e5e2e1'
  on-surface-variant: '#e8bcb6'
  inverse-surface: '#e5e2e1'
  inverse-on-surface: '#313030'
  outline: '#ae8782'
  outline-variant: '#5e3f3b'
  surface-tint: '#ffb4aa'
  primary: '#ffb4aa'
  on-primary: '#690003'
  primary-container: '#e61919'
  on-primary-container: '#fffbff'
  inverse-primary: '#c0000b'
  secondary: '#fff9e4'
  on-secondary: '#353100'
  secondary-container: '#f0e000'
  on-secondary-container: '#6a6200'
  tertiary: '#c9c6c5'
  on-tertiary: '#313030'
  tertiary-container: '#767474'
  on-tertiary-container: '#f7feff'
  error: '#ffb4ab'
  on-error: '#690005'
  error-container: '#93000a'
  on-error-container: '#ffdad6'
  primary-fixed: '#ffdad5'
  primary-fixed-dim: '#ffb4aa'
  on-primary-fixed: '#410001'
  on-primary-fixed-variant: '#930006'
  secondary-fixed: '#f6e611'
  secondary-fixed-dim: '#d8ca00'
  on-secondary-fixed: '#1f1c00'
  on-secondary-fixed-variant: '#4e4800'
  tertiary-fixed: '#e5e2e1'
  tertiary-fixed-dim: '#c9c6c5'
  on-tertiary-fixed: '#1c1b1b'
  on-tertiary-fixed-variant: '#474646'
  background: '#131313'
  on-background: '#e5e2e1'
  surface-variant: '#353535'
typography:
  headline-xl:
    fontFamily: Archivo Narrow
    fontSize: 48px
    fontWeight: '700'
    lineHeight: '1.1'
    letterSpacing: -0.02em
  headline-lg:
    fontFamily: Archivo Narrow
    fontSize: 32px
    fontWeight: '700'
    lineHeight: '1.2'
  headline-lg-mobile:
    fontFamily: Archivo Narrow
    fontSize: 24px
    fontWeight: '700'
    lineHeight: '1.2'
  body-lg:
    fontFamily: Archivo Narrow
    fontSize: 18px
    fontWeight: '400'
    lineHeight: '1.5'
  body-md:
    fontFamily: Archivo Narrow
    fontSize: 16px
    fontWeight: '400'
    lineHeight: '1.5'
  label-md:
    fontFamily: Archivo Narrow
    fontSize: 14px
    fontWeight: '600'
    lineHeight: '1.2'
    letterSpacing: 0.05em
  label-sm:
    fontFamily: Archivo Narrow
    fontSize: 12px
    fontWeight: '700'
    lineHeight: '1.1'
    letterSpacing: 0.1em
spacing:
  base: 4px
  xs: 4px
  sm: 8px
  md: 16px
  lg: 24px
  xl: 40px
  gutter: 16px
  margin-mobile: 16px
  margin-desktop: 32px
---

## Brand & Style

This design system is built on the principles of **High-Contrast Brutalism** and **Technical Performance**. It evokes a sense of urgency, precision, and raw energy. Drawing inspiration from action-thriller editorial design, it utilizes a "dark mode by default" philosophy to create a high-tension backdrop for vibrant, aggressive accents.

The target audience consists of power users who value efficiency and speed, such as those in data analytics, sports performance, or high-stakes monitoring. The aesthetic is unapologetically bold, utilizing tight spacing, heavy borders, and a stark lack of traditional soft shadows to maintain a focused, no-nonsense atmosphere.

## Colors

The palette is derived from high-impact editorial imagery, optimized for a dark environment.

- **Primary (Bold Red):** Used exclusively for critical actions, primary branding, and "high-alert" data states.
- **Secondary (Energetic Yellow):** Reserved for secondary call-to-actions, warnings, and highlighting key text passages to ensure they "pop" against the dark background.
- **Base (Deep Black):** The foundation of the UI. Backgrounds use a pure black (#0D0D0D) to maximize contrast with white and yellow text.
- **Neutral (Slate Grey):** Used for borders and surface layering to distinguish between UI containers without breaking the dark immersion.

## Typography

This design system uses **Archivo Narrow** exclusively to maintain a cohesive, technical, and athletic feel. The typeface’s condensed proportions allow for high information density while maintaining an authoritative presence. 

Headlines should be set in Uppercase with tight tracking to mimic cinematic title cards. Body text remains legible through generous line-height, while labels utilize increased tracking and heavy weights to denote metadata and status.

## Layout & Spacing

The layout follows a **Rigid Grid** model, emphasizing structure and alignment. 
- **Desktop:** 12-column grid with a fixed maximum width of 1440px. 
- **Mobile:** 4-column fluid grid.

The spacing rhythm is based on a **4px baseline**, encouraging tight, compact groupings that reflect the "Technical" aspect of the brand. Margins are kept lean to maximize usable screen real estate, emphasizing content over whitespace.

## Elevation & Depth

In line with the Brutalist influence, this system rejects soft shadows. Depth is achieved through **Tonal Layering** and **Bold Outlines**:

- **Layer 0:** Deep Black (#0D0D0D) for the main canvas.
- **Layer 1:** Neutral Slate (#1A1A1A) for cards and containers.
- **Outlines:** High-contrast 1px or 2px borders are used to define interactive areas.
- **Active State:** Elements "lift" not through shadows, but by changing border color to the Secondary Yellow or Primary Red, creating a visual "glow" through pure color contrast.

## Shapes

The shape language is strictly **Sharp**. To reinforce the aggressive, athletic, and technical narrative, all corners have a 0px radius. This applies to buttons, input fields, cards, and avatars. The use of sharp 90-degree angles creates a sense of structural integrity and digital precision.

## Components

- **Buttons:** Primary buttons are Solid Bold Red with Black text, set in all-caps bold typography. Secondary buttons use 2px Red borders with transparent backgrounds.
- **Input Fields:** Black background with 1px Neutral borders. On focus, the border shifts to Secondary Yellow.
- **Chips:** Small, rectangular tags with Primary Red backgrounds for "Active" and Deep Black backgrounds with white borders for "Inactive."
- **Data Viz:** Use the Bold Red and Energetic Yellow for primary metrics. Use Slate Grey for baseline or historical data.
- **Cards:** No rounded corners. Borders should be 1px Slate Grey. Use a "corner accent" (a small red triangle or L-shape) in the top right to denote featured content.
- **Lists:** Separated by 1px horizontal Slate Grey lines. High-density padding (8px vertical).