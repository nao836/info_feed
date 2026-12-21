import { QueryClient, QueryClientProvider } from '@tanstack/react-query'
import { RouterProvider, createRouter } from '@tanstack/react-router'
import { StrictMode } from 'react'
import { createRoot } from 'react-dom/client'
import './index.css'
import { routeTree } from './routeTree.gen'

const queryClient = new QueryClient({
  // 同じ絞り込みに戻ったときは、1分以内なら読み直さずに前の結果を使う
  defaultOptions: { queries: { staleTime: 60_000 } },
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
