/**
 * Cloudflare Worker Proxy untuk Aku Bantu (REST Interactions API + Live WebSocket).
 *
 * Keunggulan:
 * - API key Google AI Studio tersimpan aman sebagai Cloudflare Secret (`GEMINI_API_KEY`),
 *   tidak pernah terekspos di bundle JavaScript/Wasm browser.
 * - Mengatasi header CORS & menyisipkan `Api-Revision: 2026-05-20` di sisi server.
 * - Mendukung WebSocket Live API (`gemini-4-live`) secara langsung.
 */

const GEMINI_UPSTREAM = 'https://generativelanguage.googleapis.com';

function corsHeaders(request, env) {
  const origin = request.headers.get('Origin') || '*';
  const allowed = env.ALLOWED_ORIGIN && env.ALLOWED_ORIGIN !== '*'
    ? env.ALLOWED_ORIGIN
    : origin;

  return {
    'Access-Control-Allow-Origin': allowed,
    'Access-Control-Allow-Methods': 'GET, POST, OPTIONS',
    'Access-Control-Allow-Headers': 'Content-Type, x-goog-api-key, Api-Revision',
    'Access-Control-Max-Age': '86400',
  };
}

export default {
  async fetch(request, env) {
    const url = new URL(request.url);

    // 0. Health check aman (tanpa membocorkan secret)
    if (url.pathname === '/health') {
      return new Response(
        JSON.stringify({
          status: 'ok',
          service: 'aku-bantu-gemini-proxy',
          configured: Boolean((env.GEMINI_API_KEY || '').trim()),
        }),
        {
          status: 200,
          headers: {
            'Content-Type': 'application/json',
            ...corsHeaders(request, env),
          },
        },
      );
    }

    // 1. Handle CORS preflight dari Flutter Web
    if (request.method === 'OPTIONS') {
      return new Response(null, {
        status: 204,
        headers: corsHeaders(request, env),
      });
    }

    // Layani static assets Cloudflare Pages untuk rute non-API terlebih dahulu
    const isApiRoute =
      url.pathname === '/v1beta/interactions' || url.pathname.startsWith('/ws/');
    if (!isApiRoute && env.ASSETS) {
      return env.ASSETS.fetch(request);
    }

    const apiKey = (env.GEMINI_API_KEY || '').trim();
    if (!apiKey) {
      return new Response(
        JSON.stringify({ error: { message: 'GEMINI_API_KEY belum diset di Cloudflare Worker Secret.' } }),
        {
          status: 500,
          headers: {
            'Content-Type': 'application/json',
            ...corsHeaders(request, env),
          },
        },
      );
    }

    // 2. Proxy WebSocket untuk Gemini Live API (gemini-4-live)
    const upgradeHeader = request.headers.get('Upgrade') || '';
    if (
      upgradeHeader.toLowerCase() === 'websocket' &&
      url.pathname.startsWith('/ws/')
    ) {
      const upstreamWsUrl = new URL(`${GEMINI_UPSTREAM}${url.pathname}`);
      upstreamWsUrl.search = url.search;
      upstreamWsUrl.searchParams.set('key', apiKey);
      return fetch(upstreamWsUrl.toString(), request);
    }

    // 3. Proxy REST API (/v1beta/interactions)
    if (url.pathname === '/v1beta/interactions' && request.method === 'POST') {
      const upstreamUrl = `${GEMINI_UPSTREAM}${url.pathname}${url.search}`;
      const upstreamHeaders = new Headers();
      upstreamHeaders.set('Content-Type', 'application/json');
      upstreamHeaders.set('x-goog-api-key', apiKey);
      upstreamHeaders.set('Api-Revision', '2026-05-20');

      const upstreamResp = await fetch(upstreamUrl, {
        method: 'POST',
        headers: upstreamHeaders,
        body: request.body,
      });

      const respHeaders = new Headers(upstreamResp.headers);
      for (const [k, v] of Object.entries(corsHeaders(request, env))) {
        respHeaders.set(k, v);
      }

      return new Response(upstreamResp.body, {
        status: upstreamResp.status,
        statusText: upstreamResp.statusText,
        headers: respHeaders,
      });
    }

    return new Response(
      JSON.stringify({ status: 'ok', service: 'aku-bantu-gemini-proxy' }),
      {
        status: 200,
        headers: {
          'Content-Type': 'application/json',
          ...corsHeaders(request, env),
        },
      },
    );
  },
};
