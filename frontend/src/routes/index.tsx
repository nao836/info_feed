import { createFileRoute } from '@tanstack/react-router'
import { isCategory, type EntriesFilter } from '../api/entries'
import { Timeline } from '../features/timeline/Timeline'

export const Route = createFileRoute('/')({
  // URL のクエリ（?category=job&source=paiza）を検証する。知らない値は「指定なし」として捨てる
  validateSearch: (search: Record<string, unknown>): EntriesFilter => ({
    category: isCategory(search.category) ? search.category : undefined,
    source:
      typeof search.source === 'string' && /^[a-z0-9_-]+$/.test(search.source)
        ? search.source
        : undefined,
  }),
  component: TimelinePage,
})

function TimelinePage() {
  const filter = Route.useSearch()
  return <Timeline filter={filter} />
}
