import { QueryClient, QueryClientProvider } from '@tanstack/react-query'
import { RouterProvider, createRouter } from '@tanstack/react-router'
import { StrictMode } from 'react'
import { createRoot } from 'react-dom/client'
import './index.css'
import { ApiError } from './api/client'
import { routeTree } from './routeTree.gen'

const queryClient = new QueryClient({
  defaultOptions: {
    queries: {
      // 同じ絞り込みに戻ったときは、1分以内なら読み直さずに前の結果を使う
      staleTime: 60_000,
      // 4xx（送った内容が原因）はやり直しても変わらないので、すぐ失敗にする。
      // 通信の失敗と 5xx は、既定と同じく3回までやり直す（failureCount は 0 から数える）
      retry: (failureCount, error) =>
        !(error instanceof ApiError && error.isClientError) && failureCount < 3,
    },
  },
})

const router = createRouter({ routeTree })

// Link・useNavigate・useSearch の型を、このアプリのルートに合わせる
declare module '@tanstack/react-router' {
  interface Register {
    router: typeof router
  }
}

createRoot(document.getElementById('root')!).render(
  <StrictMode>
    <QueryClientProvider client={queryClient}>
      <RouterProvider router={router} />
    </QueryClientProvider>
  </StrictMode>,
)
