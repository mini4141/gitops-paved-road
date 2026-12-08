export interface AppRow {
  name: string;
  namespace: string;
  sync: string;
  health: string;
  revision: string;
  image: string;
}

interface ArgoApp {
  metadata: { name: string };
  spec: { destination: { namespace?: string } };
  status: {
    sync?: { status?: string; revision?: string };
    health?: { status?: string };
    summary?: { images?: string[] };
  };
}

/** Registry host names contain the AWS account id; the portal never shows it. */
export const maskAccountIds = (s: string): string => s.replace(/\b\d{12}\b/g, "<ACCOUNT_ID>");

/** Map the ArgoCD /api/v1/applications response to the rows the portal shows. */
export function toRows(body: { items?: ArgoApp[] }): AppRow[] {
  return (body.items ?? []).map((a) => ({
    name: a.metadata.name,
    namespace: a.spec.destination.namespace ?? "-",
    sync: a.status.sync?.status ?? "Unknown",
    health: a.status.health?.status ?? "Unknown",
    revision: (a.status.sync?.revision ?? "").slice(0, 7),
    image: maskAccountIds((a.status.summary?.images ?? []).join(", ")),
  }));
}
