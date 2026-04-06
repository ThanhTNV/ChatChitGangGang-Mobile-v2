enum AppFlavor { dev, staging, prod }

AppFlavor appFlavorFromString(String raw) {
  switch (raw.toLowerCase().trim()) {
    case 'staging':
      return AppFlavor.staging;
    case 'prod':
      return AppFlavor.prod;
    default:
      return AppFlavor.dev;
  }
}
