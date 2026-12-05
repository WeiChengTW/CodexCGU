import { defineConfig, type Plugin } from 'vite'
import react from '@vitejs/plugin-react'
import { createSyncMiddleware } from './server/cgu-sync.ts'

function localSync(): Plugin {
  return {
    name: 'cgu-local-sync',
    configureServer(server) {
      server.middlewares.use(createSyncMiddleware())
    },
    configurePreviewServer(server) {
      server.middlewares.use(createSyncMiddleware())
    },
  }
}

export default defineConfig({
  plugins: [react(), localSync()],
  server: {
    host: '127.0.0.1',
    fs: {
      deny: ['.env', '.env.*', '*.{crt,pem}', '**/.git/**', '**/data/**', '**/*.db', '**/*.sqlite*', '**/server/**'],
    },
  },
})
