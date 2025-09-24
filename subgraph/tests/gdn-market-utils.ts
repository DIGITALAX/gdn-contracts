import { newMockEvent } from "matchstick-as"
import { ethereum, BigInt, Address } from "@graphprotocol/graph-ts"
import { CollectionPurchased } from "../generated/GDNMarket/GDNMarket"

export function createCollectionPurchasedEvent(
  collectionId: BigInt,
  buyer: Address,
  tokenIds: Array<BigInt>
): CollectionPurchased {
  let collectionPurchasedEvent = changetype<CollectionPurchased>(newMockEvent())

  collectionPurchasedEvent.parameters = new Array()

  collectionPurchasedEvent.parameters.push(
    new ethereum.EventParam(
      "collectionId",
      ethereum.Value.fromUnsignedBigInt(collectionId)
    )
  )
  collectionPurchasedEvent.parameters.push(
    new ethereum.EventParam("buyer", ethereum.Value.fromAddress(buyer))
  )
  collectionPurchasedEvent.parameters.push(
    new ethereum.EventParam(
      "tokenIds",
      ethereum.Value.fromUnsignedBigIntArray(tokenIds)
    )
  )

  return collectionPurchasedEvent
}
