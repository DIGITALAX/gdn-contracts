import { newMockEvent } from "matchstick-as"
import { ethereum, BigInt, Address } from "@graphprotocol/graph-ts"
import {
  CollectionCreated,
  CollectionUpdated,
  DesignerDeleted,
  DesignerRegistered,
  DesignerUpdated,
  DropCreated
} from "../generated/GDNDesigners/GDNDesigners"

export function createCollectionCreatedEvent(
  dropId: BigInt,
  collectionId: BigInt
): CollectionCreated {
  let collectionCreatedEvent = changetype<CollectionCreated>(newMockEvent())

  collectionCreatedEvent.parameters = new Array()

  collectionCreatedEvent.parameters.push(
    new ethereum.EventParam("dropId", ethereum.Value.fromUnsignedBigInt(dropId))
  )
  collectionCreatedEvent.parameters.push(
    new ethereum.EventParam(
      "collectionId",
      ethereum.Value.fromUnsignedBigInt(collectionId)
    )
  )

  return collectionCreatedEvent
}

export function createCollectionUpdatedEvent(
  collectionId: BigInt,
  tokenIds: Array<BigInt>
): CollectionUpdated {
  let collectionUpdatedEvent = changetype<CollectionUpdated>(newMockEvent())

  collectionUpdatedEvent.parameters = new Array()

  collectionUpdatedEvent.parameters.push(
    new ethereum.EventParam(
      "collectionId",
      ethereum.Value.fromUnsignedBigInt(collectionId)
    )
  )
  collectionUpdatedEvent.parameters.push(
    new ethereum.EventParam(
      "tokenIds",
      ethereum.Value.fromUnsignedBigIntArray(tokenIds)
    )
  )

  return collectionUpdatedEvent
}

export function createDesignerDeletedEvent(
  designerId: BigInt
): DesignerDeleted {
  let designerDeletedEvent = changetype<DesignerDeleted>(newMockEvent())

  designerDeletedEvent.parameters = new Array()

  designerDeletedEvent.parameters.push(
    new ethereum.EventParam(
      "designerId",
      ethereum.Value.fromUnsignedBigInt(designerId)
    )
  )

  return designerDeletedEvent
}

export function createDesignerRegisteredEvent(
  designer: Address,
  designerId: BigInt
): DesignerRegistered {
  let designerRegisteredEvent = changetype<DesignerRegistered>(newMockEvent())

  designerRegisteredEvent.parameters = new Array()

  designerRegisteredEvent.parameters.push(
    new ethereum.EventParam("designer", ethereum.Value.fromAddress(designer))
  )
  designerRegisteredEvent.parameters.push(
    new ethereum.EventParam(
      "designerId",
      ethereum.Value.fromUnsignedBigInt(designerId)
    )
  )

  return designerRegisteredEvent
}

export function createDesignerUpdatedEvent(
  designerId: BigInt,
  uri: string
): DesignerUpdated {
  let designerUpdatedEvent = changetype<DesignerUpdated>(newMockEvent())

  designerUpdatedEvent.parameters = new Array()

  designerUpdatedEvent.parameters.push(
    new ethereum.EventParam(
      "designerId",
      ethereum.Value.fromUnsignedBigInt(designerId)
    )
  )
  designerUpdatedEvent.parameters.push(
    new ethereum.EventParam("uri", ethereum.Value.fromString(uri))
  )

  return designerUpdatedEvent
}

export function createDropCreatedEvent(dropId: BigInt): DropCreated {
  let dropCreatedEvent = changetype<DropCreated>(newMockEvent())

  dropCreatedEvent.parameters = new Array()

  dropCreatedEvent.parameters.push(
    new ethereum.EventParam("dropId", ethereum.Value.fromUnsignedBigInt(dropId))
  )

  return dropCreatedEvent
}
