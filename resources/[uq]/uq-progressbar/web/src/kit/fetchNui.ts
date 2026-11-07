export const isEnvBrowser = (): boolean => !(window as any).invokeNative

export async function fetchNui<T = unknown>(event: string, data: unknown = {}, mock?: T): Promise<T> {
  if (isEnvBrowser()) return (mock ?? ({} as T))
  const resource = (window as any).GetParentResourceName?.() ?? 'uq-progressbar'
  const res = await fetch(`https://${resource}/${event}`, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json; charset=UTF-8' },
    body: JSON.stringify(data),
  })
  return res.json()
}
