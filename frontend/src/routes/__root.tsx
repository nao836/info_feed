import { ReactQueryDevtools } from '@tanstack/react-query-devtools'
import { Outlet, createRootRoute } from '@tanstack/react-router'
import { TanStackRouterDevtools } from '@tanstack/react-router-devtools'
import styles from './-root.module.css'

export const Route = createRootRoute({
  component: RootLayout,
})

function RootLayout() {
  return (
    <div className={styles.page}>
      <header className={styles.header}>
        <h1>info_feed</h1>
      </header>
      <main>
        <Outlet />
      </main>
      {/* 開発中だけ、ルートとキャッシュの中身を見る道具を出す */}
      {import.meta.env.DEV && (
        <>
          <TanStackRouterDevtools position="bottom-right" />
          <ReactQueryDevtools buttonPosition="bottom-left" />
        </>
      )}
    </div>
  )
}
