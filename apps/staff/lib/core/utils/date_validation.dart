/// True when a pickup estimate is not in the future.
bool isPastPickup(DateTime value, {DateTime? now}) =>
    !value.isAfter(now ?? DateTime.now());
