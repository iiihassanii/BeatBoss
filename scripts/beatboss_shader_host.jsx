import React from 'react';
import {createRoot} from 'react-dom/client';
import {MeshGradient, GrainGradient, DotGrid, DotOrbit, Warp, Waves, Water, Voronoi, Swirl, SmokeRing, StaticRadialGradient, NeuroNoise, Metaballs, GodRays, Spiral, Dithering, PulsingBorder, ColorPanels, StaticMeshGradient, SimplexNoise, PerlinNoise} from '@paper-design/shaders-react';
import presets from './beatboss_shader_presets.json';

const renderers = new Map(Object.entries({
  'mesh-gradient': MeshGradient, 'grain-gradient': GrainGradient,
  'dot-grid': DotGrid, 'dot-orbit': DotOrbit, warp: Warp, waves: Waves,
  water: Water, voronoi: Voronoi, swirl: Swirl, 'smoke-ring': SmokeRing,
  'static-radial-gradient': StaticRadialGradient, 'neuro-noise': NeuroNoise,
  metaballs: Metaballs, 'god-rays': GodRays, spiral: Spiral, dithering: Dithering,
  'pulsing-border': PulsingBorder, 'color-panels': ColorPanels,
  'static-mesh-gradient': StaticMeshGradient, 'simplex-noise': SimplexNoise,
  'perlin-noise': PerlinNoise,
}));
const styles = new Map(presets.map(p => [p.id, p]));
const staticKinds = new Set(['dot-grid','waves','static-mesh-gradient','static-radial-gradient']);
const el = document.getElementById('surface');
const root = createRoot(el, {onUncaughtError: () => post('unsupported')});
let state = { id: null, colors: null, playing: true, frame: null };
let supported;
let displayedColors = null;
let paletteTimer = 0;
let deformation = 0;
const hex = /^#[a-fA-F0-9]{6}$/;
const dark = c => /^#[0-9a-f]{6}$/i.test(c) && parseInt(c.slice(1,3),16)+parseInt(c.slice(3,5),16)+parseInt(c.slice(5,7),16)<100;
function post(message) { window.ShaderStatus?.postMessage(message); }
function capabilities() {
  if (supported != null) return supported;
  const canvas = document.createElement('canvas');
  const gl = canvas.getContext('webgl2');
  supported = !!gl;
  gl?.getExtension('WEBGL_lose_context')?.loseContext();
  return supported;
}
function adaptProps(preset, colors) {
  const {id,props} = preset;
  if (!colors) return props;
  const copy = {...props};
  if (props.colors) copy.colors = props.colors.map((c,i) => dark(c) ? c : colors[i % colors.length]);
  for (const [i,key] of ['colorFront','colorMid','colorHighlight','colorFill','colorStroke'].entries()) {
    if (props[key]) copy[key] = colors[i % colors.length];
  }
  if (props.colorBack) copy.colorBack = colors[3] ?? colors[1];
  const [mid, low, high] = colors;
  switch (id) {
    case 'grain-gradient':
      Object.assign(copy, {colors:[mid, high, low, mid], shape:'corners', softness:.57, intensity:.58, noise:.33});
      break;
    case 'grain-sunset':
      Object.assign(copy, {colors:[low, mid, high, mid], shape:'wave', rotation:-18, softness:.72, intensity:.35, noise:.42});
      break;
    case 'grain-pastel':
      Object.assign(copy, {colors:[high, mid, high, low], shape:'ripple', colorBack:mid, scale:.72, rotation:28, softness:.80, intensity:.70, noise:.22});
      break;
    case 'mesh-aurora':
      Object.assign(copy, {colors:[low, high, mid, low], distortion:.83, swirl:.73, scale:1.32, rotation:34});
      break;
    case 'mesh-citrus':
      Object.assign(copy, {colors:[high, mid, low, high], distortion:.46, swirl:.16, scale:.78, rotation:-33});
      break;
  }
  return copy;
}
function render() {
  if (!state.id || !capabilities()) { post('unsupported'); return; }
  const preset = styles.get(state.id);
  const Mode = renderers.get(preset.kind);
  let props = adaptProps(preset, displayedColors);
  const d = deformation;
  if (d) {
    const angle = props.rotation ?? 0;
    const scale = props.scale ?? 1;
    props = {...props, rotation: angle + 28 * d,
      scale: scale * (1 + .50 * d), offsetX: (props.offsetX ?? 0) + .13 * d};
    if (preset.kind === 'mesh-gradient') {
      props.distortion = Math.min(1, (props.distortion ?? .60) + .46 * d);
      props.swirl = Math.min(1, (props.swirl ?? .3) + .58 * d);
    } else if (preset.kind === 'grain-gradient') {
      props.intensity = Math.min(1, (props.intensity ?? .50) + .48 * d);
    }
  }
  const speed = state.playing ? props.speed : 0;
  const motion = staticKinds.has(preset.kind) ? {} : {speed, frame: state.frame ?? 0};
  root.render(<Mode key={state.id} {...props} {...motion} width="100%" height="100%" />);
}
window.BeatBossShader = {
  bend(value = 0) {
    const next = Number.isFinite(value) ? Math.max(0, Math.min(1, value)) : 0;
    if (next === deformation) return;
    deformation = next;
    el.style.transform = next
      ? `scale(${1 + next*.48}, ${1 + next*.34}) skewX(${next*19}deg) rotate(${next*13}deg)` : '';
    if (state.id) render();
  },
  update({id, colors = null, playing = true, frame = null} = {}) {
    if (!styles.has(id)) return false;
    if (!Array.isArray(colors) || colors.length !== 4 || !colors.every(c => typeof c==='string' && hex.test(c))) colors = null;
    const animatePalette = id === state.id && displayedColors && colors &&
      displayedColors.length === colors.length && displayedColors.some((c,i) => c !== colors[i]) && playing;
    state = { id, colors, playing: playing === true, frame: Number.isFinite(frame) && frame >= 0 ? frame : null };
    clearInterval(paletteTimer);
    if (animatePalette) {
      const prior = displayedColors.slice();
      let step = 0;
      paletteTimer = setInterval(() => {
        const t = ++step / 12;
        displayedColors = colors.map((c,i) => {
          const from = parseInt(prior[i].slice(1),16), to = parseInt(c.slice(1),16);
          return '#' + [16,8,0].map(bit => Math.round(((from >> bit) & 255)*(1-t) + ((to >> bit)&255)*t).toString(16).padStart(2,'0')).join('');
        });
        if (step >= 12) clearInterval(paletteTimer);
        render();
      }, 42);
    } else {
      displayedColors = colors;
      render();
    }
    return true;
  },
};
new MutationObserver(() => {
  const canvas = el.querySelector('canvas');
  if (canvas && !canvas.dataset.beatbossBound) {
    canvas.dataset.beatbossBound = 'true';
    canvas.addEventListener('webglcontextlost', () => post('unsupported'));
    requestAnimationFrame(() => requestAnimationFrame(() => {
      if (canvas.isConnected && canvas.parentElement.paperShaderMount) post('ready');
    }));
  }
}).observe(el, { subtree: true, childList: true });
