import { defineConfig, loadEnv } from 'vite'
import react from '@vitejs/plugin-react'

export default defineConfig(({ mode }) => {
  const env = loadEnv(mode, process.cwd(), '')
  const target = env.VITE_API_TARGET || 'http://localhost:8080'
  return {
    plugins: [react()],
    build: { outDir: 'dist', sourcemap: false, chunkSizeWarningLimit: 900 },
    server: {
      port: 5173,
      proxy: { '/api': { target, changeOrigin: false, xfwd: true } },
    },
    test: { environment: 'node', include: ['src/**/*.test.ts'] },
  }
})
