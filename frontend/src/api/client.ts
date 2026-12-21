// Rails の API を呼ぶ共通の処理（docs/design.md 9章）。
// 失敗したときは、画面の文言ではなく「何が起きたか」（ステータス・種類・原因のパラメーター）だけを ApiError に持たせる。
// 文言は画面の側で決める

// サーバーが返すエラーの種類（problem+json の type）
export const PROBLEM_TYPES = {
  invalidParameter: '/problems/invalid-parameter',
} as const

export class ApiError extends Error {
  readonly status: number
  readonly type: string | null
  readonly parameter: string | null
  readonly detail: string | null // サーバーの説明（人が読む文）。判断には使わない

  constructor(status: number, problem: Problem | null) {
    // message は記録用。画面には出さない
    super(`API ${status}${problem?.title ? ` ${problem.title}` : ''}`)
    this.name = 'ApiError'
    this.status = status
    this.type = problem?.type ?? null
    this.parameter = problem?.parameter ?? null
    this.detail = problem?.detail ?? null
  }

  // 4xx（送った内容が原因）。やり直しても結果は変わらない
  get isClientError(): boolean {
    return this.status >= 400 && this.status < 500
  }
}

// RFC 9457（Problem Details）の形
type Problem = {
  type?: string
  title?: string
  status?: number
  detail?: string
  parameter?: string
}

// GET して JSON を返す。通信の失敗（TypeError）と取り消し（AbortError）は、包まずにそのまま投げる
// （取り消しは TanStack Query が自分で扱うため）
export async function apiGet<T>(path: string, signal: AbortSignal): Promise<T> {
  const response = await fetch(path, { signal })
  if (!response.ok) throw await toApiError(response)
  return response.json() as Promise<T>
}

async function toApiError(response: Response): Promise<ApiError> {
  // problem+json でないとき（Rails の 500 のページ、プロキシの 502 など）は、ステータスだけで判断する
  const isProblem = response.headers.get('content-type')?.startsWith('application/problem+json')
  const problem: Problem | null = isProblem ? await response.json().catch(() => null) : null
  return new ApiError(response.status, problem)
}
