import { BigInt, ByteArray, Bytes, store } from "@graphprotocol/graph-ts";
import {
  CollectionCreated as CollectionCreatedEvent,
  CollectionUpdated as CollectionUpdatedEvent,
  CollectionDeleted as CollectionDeletedEvent,
  CollectionReassigned as CollectionReassignedEvent,
  DesignerDeleted as DesignerDeletedEvent,
  DesignerRegistered as DesignerRegisteredEvent,
  DesignerTransfered as DesignerTransferedEvent,
  DesignerUpdated as DesignerUpdatedEvent,
  DropCreated as DropCreatedEvent,
  DropDeleted as DropDeletedEvent,
  GDNDesigners,
} from "../generated/GDNDesigners/GDNDesigners";
import { Collection, Drop, Designer } from "../generated/schema";
import {
  DesignerMetadata as DesignerMetadataTemplate,
  CollectionMetadata as CollectionMetadataTemplate,
  DropMetadata as DropMetadataTemplate,
} from "../generated/templates";

export function handleCollectionCreated(event: CollectionCreatedEvent): void {
  let entity = new Collection(
    Bytes.fromByteArray(ByteArray.fromBigInt(event.params.collectionId))
  );
  entity.dropId = event.params.dropId;
  entity.collectionId = event.params.collectionId;
  entity.collectionContract = event.address as Bytes;
  entity.blockNumber = event.block.number;
  entity.blockTimestamp = event.block.timestamp;
  entity.transactionHash = event.transaction.hash;

  let designers = GDNDesigners.bind(event.address);
  let collection = designers.getCollection(event.params.collectionId);
  let drop = designers.getDrop(event.params.dropId);

  entity.edition = collection.edition;
  entity.price = collection.price;
  entity.uri = collection.uri;
  entity.designerId = drop.designerId;
  entity.designerProfile = Bytes.fromByteArray(
    ByteArray.fromBigInt(drop.designerId)
  );
  let ipfsHash = (entity.uri as string).split("/").pop();
  if (ipfsHash != null) {
    entity.metadata = ipfsHash;
    CollectionMetadataTemplate.create(ipfsHash);
  }

  entity.tokenIds = collection.tokenIds;
  entity.drop = Bytes.fromByteArray(ByteArray.fromBigInt(event.params.dropId));

  entity.save();

  let dropEntity = Drop.load(
    Bytes.fromByteArray(ByteArray.fromBigInt(event.params.dropId))
  );

  if (dropEntity) {
    let colls = dropEntity.collections;

    if (!colls) {
      colls = [];
    }

    let alreadyExists = false;
    for (let i = 0; i < colls.length; i++) {
      if (colls[i].equals(entity.id)) {
        alreadyExists = true;
        break;
      }
    }

    if (!alreadyExists) {
      colls.push(entity.id);
    }

    dropEntity.collections = colls;

    dropEntity.save();
  }

  let designerEntity = Designer.load(
    Bytes.fromByteArray(ByteArray.fromBigInt(drop.designerId))
  );

  if (designerEntity) {
    let drops = designerEntity.drops;

    if (!drops) {
      drops = [];
    }

    let dropExists = false;
    let dropIdBytes = Bytes.fromByteArray(ByteArray.fromBigInt(event.params.dropId));
    for (let i = 0; i < drops.length; i++) {
      if (drops[i].equals(dropIdBytes)) {
        dropExists = true;
        break;
      }
    }

    if (!dropExists) {
      drops.push(dropIdBytes);
    }

    let collections = designerEntity.collections;

    if (!collections) {
      collections = [];
    }

    let collectionExists = false;
    for (let i = 0; i < collections.length; i++) {
      if (collections[i].equals(entity.id)) {
        collectionExists = true;
        break;
      }
    }

    if (!collectionExists) {
      collections.push(entity.id);
    }

    let designer = designers.getDesigner(designerEntity.designerId);

    designerEntity.drops = drops;
    designerEntity.collections = collections;
    designerEntity.w3fReceived = designer.w3fReceived;
    designerEntity.lastActivity = designer.lastActivity;
    designerEntity.totalSales = designer.totalSales;

    designerEntity.save();
  }
}

export function handleCollectionUpdated(event: CollectionUpdatedEvent): void {
  let entity = Collection.load(
    Bytes.fromByteArray(ByteArray.fromBigInt(event.params.collectionId))
  );
  if (entity) {
    let tokenIds = entity.tokenIds;

    if (!tokenIds) {
      tokenIds = [];
    }

    for (let i = 0; i < event.params.tokenIds.length; i++) {
      tokenIds.push(event.params.tokenIds[i]);
    }
    entity.save();
  }
}

export function handleDesignerDeleted(event: DesignerDeletedEvent): void {
  let entity = Designer.load(
    Bytes.fromByteArray(ByteArray.fromBigInt(event.params.designerId))
  );
  if (entity) {
    if (entity.drops) {
      for (let i = 0; i < (entity.drops as Bytes[]).length; i++) {
        let dropId = (entity.drops as Bytes[])[i];
        let drop = Drop.load(dropId);

        if (drop && drop.collections) {
          for (let j = 0; j < (drop.collections as Bytes[]).length; j++) {
            let collectionId = (drop.collections as Bytes[])[j];
            store.remove("Collection", collectionId.toHexString());
          }
        }

        store.remove("Drop", dropId.toHexString());
      }
    }

    store.remove("Designer", entity.id.toHexString());
  }
}

export function handleDesignerRegistered(event: DesignerRegisteredEvent): void {
  let entity = new Designer(
    Bytes.fromByteArray(ByteArray.fromBigInt(event.params.designerId))
  );
  entity.wallet = event.params.designer;
  entity.designerId = event.params.designerId;

  entity.blockNumber = event.block.number;
  entity.blockTimestamp = event.block.timestamp;
  entity.transactionHash = event.transaction.hash;

  let designers = GDNDesigners.bind(event.address);
  let designer = designers.getDesigner(event.params.designerId);

  entity.w3fReceived = designer.w3fReceived;
  entity.lastActivity = designer.lastActivity;
  entity.totalSales = designer.totalSales;
  entity.uniqueBuyers = designer.uniqueBuyers;
  entity.uri = designer.uri;

  let ipfsHash = (entity.uri as string).split("/").pop();
  if (ipfsHash != null) {
    entity.metadata = ipfsHash;
    DesignerMetadataTemplate.create(ipfsHash);
  }
  entity.save();
}

export function handleDesignerTransfered(event: DesignerTransferedEvent): void {
  let entity = Designer.load(
    Bytes.fromByteArray(ByteArray.fromBigInt(event.params.designerId))
  );
  if (entity) {
    entity.wallet = event.params.newWallet;
    entity.save();
  }
}

export function handleDesignerUpdated(event: DesignerUpdatedEvent): void {
  let designers = GDNDesigners.bind(event.address);
  let designer = designers.getDesigner(event.params.designerId);

  let entity = Designer.load(
    Bytes.fromByteArray(ByteArray.fromBigInt(event.params.designerId))
  );
  if (entity) {
    entity.uri = designer.uri;

    let ipfsHash = (entity.uri as string).split("/").pop();
    if (ipfsHash != null) {
      entity.metadata = ipfsHash;
      DesignerMetadataTemplate.create(ipfsHash);
    }

    entity.save();
  }
}

export function handleDropCreated(event: DropCreatedEvent): void {
  let entity = new Drop(
    Bytes.fromByteArray(ByteArray.fromBigInt(event.params.dropId))
  );

  let designers = GDNDesigners.bind(event.address);
  let drop = designers.getDrop(event.params.dropId);

  entity.dropId = event.params.dropId;
  entity.designerId = drop.designerId;
  entity.designerProfile = Bytes.fromByteArray(
    ByteArray.fromBigInt(drop.designerId)
  );
  entity.uri = drop.uri;

  let ipfsHash = (entity.uri as string).split("/").pop();
  if (ipfsHash != null) {
    entity.metadata = ipfsHash;
    DropMetadataTemplate.create(ipfsHash);
  }

  let collections: Bytes[] = [];

  for (let i = 0; i < drop.collections.length; i++) {
    collections.push(
      Bytes.fromByteArray(ByteArray.fromBigInt(drop.collections[i]))
    );
  }
  entity.collections = collections;

  entity.blockNumber = event.block.number;
  entity.blockTimestamp = event.block.timestamp;
  entity.transactionHash = event.transaction.hash;

  entity.save();

  let designerEntity = Designer.load(
    Bytes.fromByteArray(ByteArray.fromBigInt(drop.designerId))
  );

  if (designerEntity) {
    let drops = designerEntity.drops;

    if (!drops) {
      drops = [];
    }

    let dropExists = false;
    let dropIdBytes = Bytes.fromByteArray(ByteArray.fromBigInt(event.params.dropId));
    for (let i = 0; i < drops.length; i++) {
      if (drops[i].equals(dropIdBytes)) {
        dropExists = true;
        break;
      }
    }

    if (!dropExists) {
      drops.push(dropIdBytes);
    }

    let designer = designers.getDesigner(designerEntity.designerId);

    designerEntity.drops = drops;
    designerEntity.w3fReceived = designer.w3fReceived;
    designerEntity.lastActivity = designer.lastActivity;
    designerEntity.totalSales = designer.totalSales;

    designerEntity.save();
  }
}

export function handleCollectionDeleted(event: CollectionDeletedEvent): void {
  let entity = Collection.load(
    Bytes.fromByteArray(ByteArray.fromBigInt(event.params.collectionId))
  );

  if (entity) {
    let dropEntity = Drop.load(
      Bytes.fromByteArray(ByteArray.fromBigInt(entity.dropId))
    );
    if (dropEntity && dropEntity.collections) {
      let collections: Bytes[] = [];
      for (let i = 0; i < (dropEntity.collections as Bytes[]).length; i++) {
        if ((dropEntity.collections as Bytes[])[i] != entity.id) {
          collections.push((dropEntity.collections as Bytes[])[i]);
        }
      }
      dropEntity.collections = collections;
      dropEntity.save();
    }

    let designerEntity = Designer.load(
      Bytes.fromByteArray(ByteArray.fromBigInt(entity.designerId))
    );
    if (designerEntity && designerEntity.collections) {
      let collections: Bytes[] = [];
      for (let i = 0; i < (designerEntity.collections as Bytes[]).length; i++) {
        if ((designerEntity.collections as Bytes[])[i] != entity.id) {
          collections.push((designerEntity.collections as Bytes[])[i]);
        }
      }
      designerEntity.collections = collections;
      designerEntity.save();
    }

    store.remove("Collection", entity.id.toHexString());
  }
}

export function handleDropDeleted(event: DropDeletedEvent): void {
  let entity = Drop.load(
    Bytes.fromByteArray(ByteArray.fromBigInt(event.params.dropId))
  );

  if (entity) {
    if (entity.collections) {
      for (let i = 0; i < (entity.collections as Bytes[]).length; i++) {
        let collection = Collection.load((entity.collections as Bytes[])[i]);
        if (collection) {
          collection.dropId = BigInt.fromI32(0);
          collection.drop = Bytes.fromByteArray(ByteArray.fromI32(0));
          collection.save();
        }
      }
    }

    let designerEntity = Designer.load(
      Bytes.fromByteArray(ByteArray.fromBigInt(entity.designerId))
    );
    if (designerEntity && designerEntity.drops) {
      let drops: Bytes[] = [];
      for (let i = 0; i < (designerEntity.drops as Bytes[]).length; i++) {
        if ((designerEntity.drops as Bytes[])[i] != entity.id) {
          drops.push((designerEntity.drops as Bytes[])[i]);
        }
      }
      designerEntity.drops = drops;
      designerEntity.save();
    }

    store.remove("Drop", entity.id.toHexString());
  }
}

export function handleCollectionReassigned(
  event: CollectionReassignedEvent
): void {
  let entity = Collection.load(
    Bytes.fromByteArray(ByteArray.fromBigInt(event.params.collectionId))
  );

  if (entity) {
    let oldDropEntity = Drop.load(
      Bytes.fromByteArray(ByteArray.fromBigInt(entity.dropId))
    );
    if (oldDropEntity && oldDropEntity.collections) {
      let collections: Bytes[] = [];
      for (let i = 0; i < (oldDropEntity.collections as Bytes[]).length; i++) {
        if ((oldDropEntity.collections as Bytes[])[i] != entity.id) {
          collections.push((oldDropEntity.collections as Bytes[])[i]);
        }
      }
      oldDropEntity.collections = collections;
      oldDropEntity.save();
    }

    entity.dropId = event.params.newDropId;
    entity.drop = Bytes.fromByteArray(
      ByteArray.fromBigInt(event.params.newDropId)
    );
    entity.save();

    let newDropEntity = Drop.load(
      Bytes.fromByteArray(ByteArray.fromBigInt(event.params.newDropId))
    );
    if (newDropEntity) {
      let collections = newDropEntity.collections;
      if (!collections) {
        collections = [];
      }
      collections.push(entity.id);
      newDropEntity.collections = collections;
      newDropEntity.save();
    }
  }
}
