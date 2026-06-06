import Foundation
import IOKit

public final class IORegistryMagicMouseInventory: MagicMouseInventoryProviding {
    public init() {}

    public func connectedMagicMouseIDs() -> Set<UInt64> {
        var iterator: io_iterator_t = 0
        guard IOServiceGetMatchingServices(
            kIOMainPortDefault,
            IOServiceMatching("AppleMultitouchDevice"),
            &iterator
        ) == KERN_SUCCESS else {
            return []
        }
        defer { IOObjectRelease(iterator) }

        var result = Set<UInt64>()
        while case let service = IOIteratorNext(iterator), service != 0 {
            defer { IOObjectRelease(service) }
            guard numberProperty("Family ID", of: service)?.int32Value
                == MagicMouseDeviceSelector.magicMouseFamilyID,
                let deviceID = numberProperty("Multitouch ID", of: service)?.uint64Value
            else {
                continue
            }
            result.insert(deviceID)
        }
        return result
    }

    private func numberProperty(
        _ key: String,
        of service: io_service_t
    ) -> NSNumber? {
        IORegistryEntryCreateCFProperty(
            service,
            key as CFString,
            kCFAllocatorDefault,
            0
        )?.takeRetainedValue() as? NSNumber
    }
}

