export function svgUrl(svg: string): string {
  return `url("data:image/svg+xml,${encodeURIComponent(svg)}")`
}

type Noise = {
  frequency: string
  octaves?: number
  seed?: number
  type?: 'fractalNoise' | 'turbulence'
  rgb: [number, number, number]
  contrast: number
  cutoff: number
}

export function noise({ frequency, octaves = 3, seed = 1, type = 'fractalNoise', rgb, contrast, cutoff }: Noise): string {
  const [r, g, b] = rgb.map((channel) => (channel / 255).toFixed(3))
  return svgUrl(
    `<svg xmlns='http://www.w3.org/2000/svg' width='256' height='256'>` +
      `<filter id='n' x='0' y='0' width='100%' height='100%'>` +
      `<feTurbulence type='${type}' baseFrequency='${frequency}' numOctaves='${octaves}' seed='${seed}' stitchTiles='stitch'/>` +
      `<feColorMatrix values='0 0 0 0 ${r} 0 0 0 0 ${g} 0 0 0 0 ${b} ${contrast} 0 0 0 ${-cutoff}'/>` +
      `</filter><rect width='100%' height='100%' filter='url(#n)'/></svg>`,
  )
}
