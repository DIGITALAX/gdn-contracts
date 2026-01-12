import {
  Bytes,
  JSONValue,
  JSONValueKind,
  dataSource,
  json,
  log,
} from "@graphprotocol/graph-ts";
import {
  DesignerMetadata,
  CollectionMetadata,
  DropMetadata,
  ModelMetadata,
} from "../generated/schema";

function extractString(
  value: JSONValue | null,
  fieldName: string
): string | null {
  if (!value || value.kind !== JSONValueKind.STRING) {
    return null;
  }
  let stringValue = value.toString();
  if (stringValue.includes("base64")) {
    log.warning("Skipping base64 encoded field: {}", [fieldName]);
    return null;
  }
  return stringValue;
}

export function handleDesignerMetadata(content: Bytes): void {
  let entityId = dataSource.stringParam();
  const obj = json.fromString(content.toString()).toObject();
  if (!obj) {
    log.error("Failed to parse JSON for DesignerMetadata: {}", [entityId]);
    return;
  }

  let metadata = new DesignerMetadata(entityId);

  let title = extractString(obj.get("title"), "title");
  if (title) metadata.title = title;
  let description = extractString(obj.get("description"), "description");
  if (description) metadata.description = description;
  let link = extractString(obj.get("link"), "link");
  if (link) metadata.link = link;
  let image = extractString(obj.get("image"), "image");
  if (image) metadata.image = image;
  let cover = extractString(obj.get("cover"), "cover");
  if (cover) metadata.cover = cover;
  metadata.save();
}

export function handleCollectionMetadata(content: Bytes): void {
  let entityId = dataSource.stringParam();
  const obj = json.fromString(content.toString()).toObject();
  if (!obj) {
    log.error("Failed to parse JSON for CollectionMetadata: {}", [entityId]);
    return;
  }

  let metadata = new CollectionMetadata(entityId);

  let title = extractString(obj.get("title"), "title");
  if (title) metadata.title = title;
  let description = extractString(obj.get("description"), "description");
  if (description) metadata.description = description;
  let media = extractString(obj.get("media"), "media");
  if (media) metadata.media = media;
  let mediaType = extractString(obj.get("mediaType"), "mediaType");
  if (mediaType) metadata.mediaType = mediaType;
  let model = extractString(obj.get("model"), "model");
  if (model) metadata.model = model;
  let prompt = extractString(obj.get("prompt"), "prompt");
  if (prompt) metadata.prompt = prompt;
  let workflow = extractString(obj.get("workflow"), "workflow");
  if (workflow) metadata.workflow = workflow;

  metadata.save();
}

export function handleDropMetadata(content: Bytes): void {
  let entityId = dataSource.stringParam();
  const obj = json.fromString(content.toString()).toObject();
  if (!obj) {
    log.error("Failed to parse JSON for DropMetadata: {}", [entityId]);
    return;
  }

  let metadata = new DropMetadata(entityId);

  let title = extractString(obj.get("title"), "title");
  if (title) metadata.title = title;
  let description = extractString(obj.get("description"), "description");
  if (description) metadata.description = description;
  let image = extractString(obj.get("image"), "image");
  if (image) metadata.image = image;

  metadata.save();
}

export function handleModelMetadata(content: Bytes): void {
  let entityId = dataSource.stringParam();
  const obj = json.fromString(content.toString()).toObject();
  if (!obj) {
    log.error("Failed to parse JSON for ModelMetadata: {}", [entityId]);
    return;
  }

  let metadata = new ModelMetadata(entityId);

  let title = extractString(obj.get("title"), "title");
  if (title) metadata.title = title;
  let description = extractString(obj.get("description"), "description");
  if (description) metadata.description = description;
  let link = extractString(obj.get("link"), "link");
  if (link) metadata.link = link;
  let image = extractString(obj.get("image"), "image");
  if (image) metadata.image = image;
  let cover = extractString(obj.get("cover"), "cover");
  if (cover) metadata.cover = cover;

  metadata.save();
}
