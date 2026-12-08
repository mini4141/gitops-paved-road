import { test } from "node:test";
import assert from "node:assert/strict";
import { toRows, maskAccountIds } from "./apps";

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

test("masks AWS account ids in image names", () => {
  assert.equal(maskAccountIds("123456789012.dkr.ecr.ap-southeast-2.amazonaws.com/x:1"), "<ACCOUNT_ID>.dkr.ecr.ap-southeast-2.amazonaws.com/x:1");
});
