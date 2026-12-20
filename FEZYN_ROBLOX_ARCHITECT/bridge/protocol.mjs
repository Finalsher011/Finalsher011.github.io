export const ALLOWED_ROOTS = new Set([
  "Workspace",
  "ReplicatedStorage",
  "ServerScriptService",
  "ServerStorage",
  "StarterGui",
  "StarterPack",
  "StarterPlayer"
]);

export const SCRIPT_CLASSES = new Set(["Script", "LocalScript", "ModuleScript"]);
const ALLOWED_MATERIALS = new Set(["SmoothPlastic", "Plastic", "Neon", "Metal", "Glass", "Wood", "Concrete"]);
const ALLOWED_SHAPES = new Set(["Block", "Ball", "Cylinder", "Wedge"]);
const MAX_FILES = 12;
const MAX_OBJECTS = 12;
const MAX_SOURCE = 120_000;

export function validateStudioPath(value) {
  if (typeof value !== "string" || value.length > 240) {
    throw new Error("O caminho do script precisa ser um texto de até 240 caracteres.");
  }

  const parts = value.split("/");
  if (parts.length < 2 || parts.length > 12 || !ALLOWED_ROOTS.has(parts[0])) {
    throw new Error("Caminho inválido. Comece por um serviço permitido, como ServerScriptService/Modules/Nome.");
  }

  for (const part of parts) {
    if (!/^[A-Za-z0-9_-]{1,64}$/.test(part) || part === "." || part === "..") {
      throw new Error("O caminho contém um nome de objeto inválido.");
    }
  }

  return parts;
}

function finiteVector(value, fallback, min, max, label) {
  const source = value && typeof value === "object" ? value : fallback;
  const vector = {};
  for (const axis of ["x", "y", "z"]) {
    const number = Number(source[axis]);
    if (!Number.isFinite(number) || number < min || number > max) {
      throw new Error(label + " inválido. Cada eixo deve ficar entre " + min + " e " + max + ".");
    }
    vector[axis] = number;
  }
  return vector;
}

export function buildOperations(files, snapshot, objects = []) {
  const safeFiles = Array.isArray(files) ? files : [];
  const safeObjects = Array.isArray(objects) ? objects : [];
  if (safeFiles.length > MAX_FILES || safeObjects.length > MAX_OBJECTS || safeFiles.length + safeObjects.length === 0 ||
      safeFiles.length + safeObjects.length > 20) {
    throw new Error("A proposta precisa conter de 1 a 20 operações, com no máximo 12 scripts e 12 objetos.");
  }

  const existingScripts = new Map();
  for (const script of (snapshot && Array.isArray(snapshot.scripts) ? snapshot.scripts : [])) {
    if (script && typeof script.path === "string") existingScripts.set(script.path, script);
  }
  const existingObjects = new Set(
    (snapshot && Array.isArray(snapshot.objects) ? snapshot.objects : [])
      .filter((item) => item && typeof item.path === "string")
      .map((item) => item.path)
  );
  const seen = new Set();

  const scriptOperations = safeFiles.map((file) => {
    if (!file || typeof file !== "object") throw new Error("Um dos arquivos gerados é inválido.");

    const path = validateStudioPath(file.path).join("/");
    if (seen.has(path)) throw new Error("O mesmo caminho foi incluído mais de uma vez: " + path);
    seen.add(path);

    const className = file.className || "ModuleScript";
    if (!SCRIPT_CLASSES.has(className)) throw new Error("Classe de script não permitida: " + String(className));
    if (typeof file.source !== "string" || file.source.length === 0 || file.source.length > MAX_SOURCE) {
      throw new Error("O código de " + path + " está vazio ou ultrapassa o limite de tamanho.");
    }

    const mode = file.mode === "update" ? "update" : "create";
    const existing = existingScripts.get(path);
    if (mode === "create" && (existing || existingObjects.has(path))) throw new Error(path + " já existe no projeto. Solicite uma atualização em vez de criar outro script.");
    if (mode === "update" && !existing) throw new Error(path + " não foi encontrado no último inventário do Studio.");
    if (mode === "update" && existing.className !== className) throw new Error("A classe atual de " + path + " não corresponde à classe proposta.");
    if (mode === "update" && typeof existing.source !== "string") throw new Error("O código original de " + path + " não está disponível no inventário. Faça uma nova análise no Studio.");

    return {
      type: "upsertScript",
      path,
      className,
      mode,
      source: file.source,
      expectedSource: mode === "update" ? existing.source : null
    };
  });

  const objectOperations = safeObjects.map((item) => {
    if (!item || typeof item !== "object") throw new Error("Uma das operações de objeto é inválida.");
    const path = validateStudioPath(item.path).join("/");
    if (seen.has(path) || existingObjects.has(path)) throw new Error("O destino de objeto já existe ou está duplicado: " + path);
    seen.add(path);

    if (item.type === "createFolder") return { type: "createFolder", path };
    if (item.type === "createRemoteEvent") return { type: "createRemoteEvent", path };
    if (item.type === "createPart") {
      const shape = item.shape || "Block";
      const material = item.material || "SmoothPlastic";
      if (!ALLOWED_SHAPES.has(shape)) throw new Error("Formato de peça não permitido: " + String(shape));
      if (!ALLOWED_MATERIALS.has(material)) throw new Error("Material não permitido: " + String(material));
      return {
        type: "createPart",
        path,
        shape,
        material,
        size: finiteVector(item.size, { x: 4, y: 1, z: 4 }, 1, 200, "Tamanho"),
        position: finiteVector(item.position, { x: 0, y: 5, z: 0 }, -10000, 10000, "Posição"),
        color: finiteVector(item.color, { x: 0.75, y: 0.77, z: 0.82 }, 0, 1, "Cor"),
        canCollide: item.canCollide !== false
      };
    }
    throw new Error("Operação de objeto não permitida: " + String(item.type));
  });

  return [...scriptOperations, ...objectOperations];
}
