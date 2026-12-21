import { tanstackRouter } from '@tanstack/router-plugin/vite'
import react from '@vitejs/plugin-react'
import { defineConfig } from 'vite'

// https://vite.dev/config/
export default defineConfig({
  plugins: [
    // src/routes/ のファイルからルートの一覧（src/routeTree.gen.ts）を作る。
    // react() より前に置く必要がある（後ろだとルートの生成が黙って失敗する）
    tanstackRouter({ target: 'react', autoCodeSplitting: true }),
    react(),
  ],
  server: {
    // 他のアプリ（frontend_study: 5173）と重ならないよう 5174 を使う。
    // 使用中なら別の番号にずれず、エラーで止める（URL を固定するため）
    port: 5174,
    strictPort: true,
    // /api/* へのリクエストを Rails（3001番）に転送する。
    // ブラウザから見ると同じオリジンになるので CORS の設定が要らない
    proxy: {
      '/api': 'http://localhost:3001',
    },
  },
})
