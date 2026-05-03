/**
 * Calls the external NPI credentialing API and returns a CredentialingResult.
 *
 * Heap note: uses JSONParser (streaming) instead of JSON.deserialize() so the
 * response body is never fully materialised into a typed wrapper object on the heap.
 * Only the four scalar fields we need are extracted before the response body goes
 * out of scope.
 */
public with sharing class CredentialingService implements ICredentialingService {
    private static final String ENDPOINT = 'callout:Credentialing_API/verify';
    private static final Integer TIMEOUT_MS = 8000;
    private static final String CLASS_NAME = 'CredentialingService';

    public CredentialingResult verify(String npiNumber) {
        HttpRequest req = new HttpRequest();
        req.setEndpoint(ENDPOINT + '?npi=' + EncodingUtil.urlEncode(npiNumber, 'UTF-8'));
        req.setMethod('GET');
        req.setTimeout(TIMEOUT_MS);
        req.setHeader('Accept', 'application/json');

        HttpResponse res = new Http().send(req);

        if (res.getStatusCode() != 200) {
            throw new CredentialingException(
                'Credentialing API status ' + res.getStatusCode() + ' for NPI: ' + npiNumber
            );
        }

        return parseResponse(res.getBody());
    }

    /**
     * Streaming JSON parse — avoids deserialising the full response body into a
     * heap-resident wrapper object. Extracts only the four fields required and lets
     * the raw body string go out of scope immediately after.
     */
    @TestVisible
    private static CredentialingResult parseResponse(String responseBody) {
        JSONParser parser = JSON.createParser(responseBody);

        Boolean isVerified = null;
        String riskTier = null;
        String verificationId = null;
        Boolean licenseActive = null;

        while (parser.nextToken() != null) {
            if (parser.getCurrentToken() == JSONToken.FIELD_NAME) {
                String field = parser.getText();
                parser.nextToken();
                if (field == 'verified') {
                    isVerified = parser.getBooleanValue();
                } else if (field == 'risk_tier') {
                    riskTier = parser.getText();
                } else if (field == 'verification_id') {
                    verificationId = parser.getText();
                } else if (field == 'license_active') {
                    licenseActive = parser.getBooleanValue();
                }
            }
        }

        return new CredentialingResult(
            isVerified == true,
            riskTier,
            verificationId,
            licenseActive == true
        );
    }

    public class CredentialingException extends Exception {
    }
}