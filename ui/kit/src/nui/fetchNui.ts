export const isEnvBrowser = (): boolean => !(window as any).invokeNative

/** POST to a Lua RegisterNUICallback. In the browser (npm run dev) it returns `mock` instead. */
export async function fetchNui<T = unknown>(event: string, data: unknown = {}, mock?: T): Promise<T> {
  if (isEnvBrowser()) return (mock ?? ({} as T))
  const resource = (window as any).GetParentResourceName?.() ?? 'nui-resource'
  const res = await fetch(`https://${resource}/${event}`, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json; charset=UTF-8' },
    body: JSON.stringify(data),
  })
  return res.json()
}
