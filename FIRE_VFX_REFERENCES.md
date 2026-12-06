# Fire visuals · 3 November 2026

User request: improve the game Molotov visual and surface spill. Research was restricted to visual behaviour and effects, without construction, fuel recipes or real weapon performance data.

- RealtimeVFXStore, **Molotov Cocktail VFX for the Unity game engine**: https://www.youtube.com/watch?v=mDswYYjOTG0 . Opened in the browser; observed playback and paused frames around 0:16 and 0:21. Useful visual references: a short impact effect, separate small residual flame areas, vertical flame tongues and smoke. This is a game VFX reference, not experimental physical evidence. No assets were copied or downloaded from the video.
- Steph Anderson, **Molotov Cocktail VFX**: https://stephandersonvfx.artstation.com/projects/OoEKLb . The artist describes a brief impact followed by residual flame and smaller areas at secondary impact locations. Read the project description; the embedded Vimeo video was not inspected.
- NIST, **Flammable and Combustible Liquid Spill/Burn Patterns**: https://www.nist.gov/publications/flammable-and-combustible-liquid-spillburn-patterns . Primary research supporting the qualitative importance of the spill footprint and substrate. The game uses arbitrary bounded sizes and timing, not experimental parameters.

Implementation: a bounded irregular set of connected floor patches, slightly biased along the incoming game projectile; short outward visual travel, delayed ignition of outer areas, animated procedural flame material, smoke, gradual fade and scorch coloration. World geometry stops the footprint and heat queries. Unsupported patches are rejected. This is a light game approximation, without fluid dynamics or prediction of real incidents.

John's attached flames, gradual darkening and ash transition are an artistic gameplay request. The 90-second transition is an invented game duration, not a claim about human physiology or real combustion.
