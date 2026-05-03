/**
 * Seam for the external NPI credentialing API.
 * Implementations are swapped via Application.Service in production and tests.
 */
public interface ICredentialingService {
    CredentialingResult verify(String npiNumber);
}