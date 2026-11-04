TABLE TENNIS WALA — DIWALI POSTER FIX

This build fixes the black/missing homepage banner.

The desktop and mobile Diwali posters are embedded DIRECTLY inside index.html.
The homepage no longer depends on Vercel/GitHub finding a banner asset path.

Responsive behavior:
- <= 640px: mobile portrait Diwali poster
- > 640px: desktop landscape Diwali poster

The original poster files are still included in assets/banners as backups.

Upload the CONTENTS of this ZIP directly to the root of the seasonal GitHub repository.
index.html must be at the repository root.
