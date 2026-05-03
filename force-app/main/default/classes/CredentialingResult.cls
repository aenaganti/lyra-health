/**
 * Immutable response wrapper returned by ICredentialingService.verify().
 * Kept as a top-level class so both the interface and the service implementation
 * can reference it without creating a circular dependency.
 */
public class CredentialingResult {
    public final Boolean isVerified;
    public final String riskTier;
    public final String verificationId;
    public final Boolean licenseActive;

    public CredentialingResult(
        Boolean isVerified,
        String riskTier,
        String verificationId,
        Boolean licenseActive
    ) {
        this.isVerified = isVerified;
        this.riskTier = riskTier;
        this.verificationId = verificationId;
        this.licenseActive = licenseActive;
    }
}