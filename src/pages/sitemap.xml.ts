import type { APIContext } from 'astro';

// Collect every static .astro route under src/pages (new pages are picked up automatically).
const pages = import.meta.glob('./**/*.astro');

export function GET({ site }: APIContext) {
  const paths = Object.keys(pages)
    .map((file) => file.replace(/^\.\//, '').replace(/\.astro$/, ''))
    // skip dynamic routes ([param]) and private files (_name) at any depth
    .filter((route) => !route.split('/').some((part) => part.startsWith('_') || part.includes('[')))
    .map((route) => {
      if (route === 'index') return '/';
      if (route.endsWith('/index')) return `/${route.slice(0, -'index'.length)}`;
      return `/${route}/`;
    })
    .sort();

  const urls = paths
    .map((path) => `  <url><loc>${new URL(path, site).href}</loc></url>`)
    .join('\n');

  const body = `<?xml version="1.0" encoding="UTF-8"?>
<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">
${urls}
</urlset>
`;

  return new Response(body, {
    headers: { 'Content-Type': 'application/xml; charset=utf-8' },
  });
}
