# BeatBoss shader backgrounds

The iOS visualizer uses bundled Paper Shaders for the 27 beUI demo presets. The
Cover Gradient and the fallback when WebGL is unavailable use Flutter drawing.
No background loads a site or sends account/track data. The only runtime inputs
are a preset ID, optional RGB values from the cover, and a local motion flag.

Source reference: https://beui.dev/components/motion/shader-background
Renderer package: https://github.com/paper-design/shaders

Rebuild from the project root with Node 22 or newer:

```sh
npm install --no-save --ignore-scripts @paper-design/shaders@0.0.84 @paper-design/shaders-react@0.0.84 react@19.2.3 react-dom@19.2.3 scheduler@0.27.0 esbuild@0.27.2
node scripts/beatboss_shader_host_build.mjs
```

`assets/beatboss_visualizer_notices.txt` contains the relevant notices. The liquid
orb (`assets/beatboss_voice_orb.frag`) adapts the MIT beUI orb source from
https://beui.dev/components/agents/voice-orb. Its shader math runs in Flutter, with
Flutter coordinate/pixel-ratio handling and output premultiplied for composition.
