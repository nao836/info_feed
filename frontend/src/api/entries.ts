import { infiniteQueryOptions } from '@tanstack/react-query'

// Rails の GET /api/entries の型（docs/design.md 9章）
export const CATEGORIES = ['job', 'it', 'hobby'] as const
export type Category = (typeof CATEGORIES)[number]

export type Entry = {
  id: number
  kind: 'job' | 'notice' | 'article'
  title: string
  url: string | null
  thumbnail_url: string | null
  published_at: string // ISO 8601（UTC）
  company_name: string | null // 求人以外は null
  source: {
    key: string
    name: string
    icon_url: string | null
  }
}

export type EntriesPage = {
  entries: Entry[]
  next_cursor: string | null // 最後のページは null
}

export type EntriesFilter = {
  category?: Category
  source?: string
}

export function isCategory(value: unknown): value is Category {
  return CATEGORIES.includes(value as Category)
}

async function fetchEntries(
  filter: EntriesFilter,
  cursor: string | null,
  signal: AbortSignal,
): Promise<EntriesPage> {
  const params = new URLSearchParams()
  if (filter.category) params.set('category', filter.category)
  if (filter.source) params.set('source', filter.source)
  if (cursor) params.set('cursor', cursor)

  const response = await fetch(`/api/entries?${params}`, { signal })
  if (!response.ok) {
    // 400 は RFC 9457（Problem Details）の形。detail に理由が入っている
    const problem = await response.json().catch(() => null)
    throw new Error(problem?.detail ?? `読み込みに失敗しました（${response.status}）`)
  }
  return response.json()
}

// 絞り込みごとに別のキャッシュにする。next_cursor を次のページの cursor に渡す
export function entriesQueryOptions(filter: EntriesFilter) {
  return infiniteQueryOptions({
    queryKey: ['entries', filter],
    queryFn: ({ pageParam, signal }) => fetchEntries(filter, pageParam, signal),
    initialPageParam: null as string | null,
    getNextPageParam: (lastPage) => lastPage.next_cursor,
  })
}
