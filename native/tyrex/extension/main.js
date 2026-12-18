import {randomUUID} from "node:crypto";

// ext:core/ops was frozen into Deno's snapshot before Tyrex registered its
// op. Capture the live binding during bootstrap, before guest code runs.
const {op_apply} = Deno.core.ops;
delete Deno.core.ops.op_apply;

globalThis.Tyrex = {
  _applications: {},
  _applyReply: (applicationId, kind, value) => {
    const entry = Tyrex._applications[applicationId];
    if (!entry) {
      return;
    }
    delete Tyrex._applications[applicationId];
    const parsed = JSON.parse(value);
    if (kind === "resolve") {
      entry.resolve(parsed);
    } else {
      entry.reject(parsed);
    }
  },
  apply: (module, functionName, args) => {
    if (typeof module !== "string") {
      throw new Error(`Not a string: ${module}`);
    }
    if (typeof functionName !== "string") {
      throw new Error(`Not a string: ${functionName}`);
    }
    if (!Array.isArray(args)) {
      throw new Error(`Not an array: ${args}`);
    }
    const applicationId = randomUUID();
    const promise = new Promise((resolve, reject) => {
      Tyrex._applications[applicationId] = {reject, resolve};
    });
    op_apply(applicationId, module, functionName, JSON.stringify(args));
    return promise;
  },
};
