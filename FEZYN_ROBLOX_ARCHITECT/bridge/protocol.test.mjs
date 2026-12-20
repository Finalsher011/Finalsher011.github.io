import test from "node:test";
import assert from "node:assert/strict";
import { buildOperations, validateStudioPath } from "./protocol.mjs";

test("aceita caminhos Roblox dentro dos serviços permitidos", () => {
  assert.deepEqual(
    validateStudioPath("ServerScriptService/Modules/CombatService"),
    ["ServerScriptService", "Modules", "CombatService"]
  );
});

test("rejeita traversal e serviços fora da allowlist", () => {
  assert.throws(() => validateStudioPath("Workspace/../ServerScriptService/Bad"));
  assert.throws(() => validateStudioPath("CoreGui/Anything"));
});

test("prepara criação de script sem sobrescrever item existente", () => {
  const operations = buildOperations([{
    path: "ReplicatedStorage/Modules/Inventory",
    className: "ModuleScript",
    mode: "create",
    source: "return {}"
  }], { scripts: [], objects: [] });

  assert.equal(operations.length, 1);
  assert.equal(operations[0].type, "upsertScript");
  assert.equal(operations[0].mode, "create");
});

test("atualização usa o código original do inventário como trava otimista", () => {
  const snapshot = {
    scripts: [{ path: "ServerScriptService/Main", className: "Script", source: "print('old')" }]
  };
  const operations = buildOperations([{
    path: "ServerScriptService/Main",
    className: "Script",
    mode: "update",
    source: "print('new')"
  }], snapshot);
  assert.equal(operations[0].expectedSource, "print('old')");
});

test("rejeita criar sobre script existente e atualizar alvo ausente", () => {
  const snapshot = {
    scripts: [{ path: "ServerScriptService/Main", className: "Script", source: "print('old')" }]
  };
  assert.throws(() => buildOperations([{
    path: "ServerScriptService/Main", className: "Script", mode: "create", source: "print('new')"
  }], snapshot));
  assert.throws(() => buildOperations([{
    path: "ServerScriptService/Missing", className: "Script", mode: "update", source: "print('new')"
  }], snapshot));
});

test("valida criacao de pasta, RemoteEvent e Part com limites", () => {
  const operations = buildOperations([], { objects: [] }, [
    { type: "createFolder", path: "ReplicatedStorage/Modules" },
    { type: "createRemoteEvent", path: "ReplicatedStorage/Remotes/InventoryChanged" },
    { type: "createPart", path: "Workspace/Build/Platform", size: { x: 12, y: 1, z: 12 } }
  ]);
  assert.deepEqual(operations.map((item) => item.type), ["createFolder", "createRemoteEvent", "createPart"]);
  assert.equal(operations[2].size.x, 12);
  assert.throws(() => buildOperations([], { objects: [] }, [
    { type: "createPart", path: "Workspace/Build/TooLarge", size: { x: 500, y: 4, z: 4 } }
  ]));
});

test("não permite criar script no caminho ocupado por outro objeto", () => {
  const snapshot = {
    scripts: [],
    objects: [{ path: "Workspace/ExistingFolder", className: "Folder" }]
  };
  assert.throws(() => buildOperations([{
    path: "Workspace/ExistingFolder",
    className: "Script",
    mode: "create",
    source: "print('x')"
  }], snapshot));
});
