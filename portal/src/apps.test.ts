import { test } from "node:test";
import assert from "node:assert/strict";
import { toRows } from "./apps";

test("maps an ArgoCD application to a portal row", () => {
  const rows = toRows({
    items: [
      {
        metadata: { name: "sample-service" },
        spec: { destination: { namespace: "apps" } },
        status: {
          sync: { status: "Synced", revision: "0123456789abcdef" },
          health: { status: "Healthy" },
          summary: { images: ["localhost:5001/sample-service:v1"] },
        },
      },
    ],
  });
  assert.deepEqual(rows[0], {
    name: "sample-service",
    namespace: "apps",
    sync: "Synced",
    health: "Healthy",
    revision: "0123456",
    image: "localhost:5001/sample-service:v1",
  });
});
