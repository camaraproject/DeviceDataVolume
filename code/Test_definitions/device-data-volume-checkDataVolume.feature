# device-data-volume-checkDataVolume
Feature: CAMARA Device Data Volume API, vwip - Operation checkDataVolume

  # Input to be provided by the implementation to the tester
  #
  # Implementation indications:
  # * List of device identifier types which are not supported, among: phoneNumber, networkAccessIdentifier, ipv4Address, ipv6Address
  #
  # Testing assets:
  # * A device object which device data volume is known by the network when connected.
  # * The known device data volume status of the testing device
  #
  # References to OAS spec schemas refer to schemas specified in device-data-volume.yaml

  Background: Common checkDataVolume setup
    Given an environment at "apiRoot"
    And the resource "/device-data-volume/vwip/check"
    And the header "Authorization" is set to a valid access token
    And the header "x-correlator" complies with the schema at "#/components/schemas/XCorrelator"
    And the request body is set by default to a request body compliant with the schema "#/components/schemas/CheckDataVolumeRequest"

##########################
# Happy path scenarios
##########################

  @device_data_volume_checkDataVolume_200.01_check_threshold_exceeded
  Scenario: Check if the remaining data volume for a device is above a given threshold
    Given a valid testing device supported by the service is provided in the request body
    And the request body is set to a valid request body
    When the request "checkDataVolume" is sent
    Then the response code is 200
    And the response header "Content-Type" is "application/json"
    And the response header "x-correlator" has same value as the request header "x-correlator"
    And the response body complies with the OAS schema at "#/components/schemas/CheckDataVolumeResponse"
    And the remaining data volume is above the requested threshold
    And the response body property "$.thresholdExceeded" is present and has value "true"
    And the response body property "$.lastStatusTime" is present and either has a valid date-time format for a time in the past, or is null

  @device_data_volume_checkDataVolume_200.02_check_threshold_not_exceeded
  Scenario: Check if the remaining data volume for a device is not above a given threshold
    Given a valid testing device supported by the service is provided in the request body
    And the request body is set to a valid request body
    When the request "checkDataVolume" is sent
    Then the response code is 200
    And the response header "Content-Type" is "application/json"
    And the response header "x-correlator" has same value as the request header "x-correlator"
    And the response body complies with the OAS schema at "#/components/schemas/CheckDataVolumeResponse"
    And the remaining data volume is below the requested threshold
    And the response body property "$.thresholdExceeded" is present and has value "false"
    And the response body property "$.lastStatusTime" is present and either has a valid date-time format for a time in the past, or is null

#################
# Error scenarios for management of input parameter device
###################

  @device_data_volume_checkDataVolume_C01.01_device_empty
  Scenario: The device value is an empty object
    Given the header "Authorization" is set to a valid access token which does not identify a single device
    And the request body property "$.device" is set to: {}
    When the request "checkDataVolume" is sent
    Then the response status code is 400
    And the response property "$.status" is 400
    And the response property "$.code" is "INVALID_ARGUMENT"
    And the response property "$.message" contains a user friendly text

  @device_data_volume_checkDataVolume_C01.02_device_identifiers_not_schema_compliant
  Scenario Outline: Some device identifier value does not comply with the schema
    Given the header "Authorization" is set to a valid access token which does not identify a single device
    And the request body property "<device_identifier>" does not comply with the OAS schema at "<oas_spec_schema>"
    When the request "checkDataVolume" is sent
    Then the response status code is 400
    And the response property "$.status" is 400
    And the response property "$.code" is "INVALID_ARGUMENT"
    And the response property "$.message" contains a user friendly text

    Examples:
      | device_identifier                | oas_spec_schema                              |
      | $.device.phoneNumber             | #/components/schemas/PhoneNumber             |
      | $.device.ipv4Address             | #/components/schemas/DeviceIpv4Address       |
      | $.device.ipv6Address             | #/components/schemas/DeviceIpv6Address       |
      | $.device.networkAccessIdentifier | #/components/schemas/NetworkAccessIdentifier |

  # This scenario may happen e.g. with 2-legged access tokens, which do not identify a single device.
  @device_data_volume_checkDataVolume_C01.03_device_not_found
  Scenario: Some identifier cannot be matched to a device
    Given the header "Authorization" is set to a valid access token which does not identify a single device
    And the request body property "$.device" is compliant with the schema, but does not identify a device whose connectivity is managed by the API provider
    When the request "checkDataVolume" is sent
    Then the response status code is 404
    And the response property "$.status" is 404
    And the response property "$.code" is "IDENTIFIER_NOT_FOUND"
    And the response property "$.message" contains a user friendly text

  @device_data_volume_checkDataVolume_C01.04_unnecessary_device
  Scenario: Device not to be included when it can be deduced from the access token
    Given the header "Authorization" is set to a valid access token identifying a device
    And the request body property "$.device" is set to a valid device, which may or may not be the same device that is identified by the access token
    When the request "checkDataVolume" is sent
    Then the response status code is 422
    And the response property "$.status" is 422
    And the response property "$.code" is "UNNECESSARY_IDENTIFIER"
    And the response property "$.message" contains a user-friendly text

  @device_data_volume_checkDataVolume_C01.05_missing_device
  Scenario: Device not included and cannot be deduced from the access token
    Given the header "Authorization" is set to a valid access token which does not identify a single device
    And the request body property "$.device" is not included
    When the request "checkDataVolume" is sent
    Then the response status code is 422
    And the response property "$.status" is 422
    And the response property "$.code" is "MISSING_IDENTIFIER"
    And the response property "$.message" contains a user-friendly text

  @device_data_volume_checkDataVolume_C01.06_unsupported_device
  Scenario: None of the provided device identifiers is supported by the implementation
    Given that some types of device identifiers are not supported by the implementation
    And the header "Authorization" is set to a valid access token which does not identify a single device
    And the request body property "$.device" only includes device identifiers not supported by the implementation
    When the request "checkDataVolume" is sent
    Then the response status code is 422
    And the response property "$.status" is 422
    And the response property "$.code" is "UNSUPPORTED_IDENTIFIER"
    And the response property "$.message" contains a user-friendly text

  # When the service is only offered to certain types of devices or subscriptions, e.g. IoT, B2C, etc.
  @device_data_volume_checkDataVolume_C01.07_device_not_supported
  Scenario: Service not available for the device
    Given that the service is not available for all devices commercialized by the API provider
#    And a valid device, identified by the token or provided in the request body, for which the service is not applicable
    And a valid device, provided in the request body, for which the service is not applicable
    When the request "checkDataVolume" is sent
    Then the response status code is 422
    And the response property "$.status" is 422
    And the response property "$.code" is "SERVICE_NOT_APPLICABLE"
    And the response property "$.message" contains a user-friendly text

#################
# Error code 400
#################

  @device_data_volume_checkDataVolume_400.01_invalid_x-correlator
  Scenario: Invalid x-correlator header
    Given the header "x-correlator" does not comply with the OAS schema at "#/components/schemas/XCorrelator"
    When the request "checkDataVolume" is sent
    Then the response status code is 400
    And the response header "Content-Type" is "application/json"
    And the response header "x-correlator", if present, does not have the same invalid value as the request header "x-correlator"
    And the response property "$.status" is 400
    And the response property "$.code" is "INVALID_ARGUMENT"
    And the response property "$.message" contains a user friendly text

#################
# Error code 401
#################

  @device_data_volume_checkDataVolume_401.01_expired_access_token
  Scenario: Expired access token
    Given the header "Authorization" is set to an expired access token
    And the request body is set to a valid request body
    When the request "checkDataVolume" is sent
    Then the response status code is 401
    And the response property "$.status" is 401
    And the response property "$.code" is "UNAUTHENTICATED"
    And the response property "$.message" contains a user friendly text

  @device_data_volume_checkDataVolume_401.02_no_authorization_header
  Scenario: No Authorization header
    Given the header "Authorization" is removed
    And the request body is set to a valid request body
    When the request "checkDataVolume" is sent
    Then the response status code is 401
    And the response property "$.status" is 401
    And the response property "$.code" is "UNAUTHENTICATED"
    And the response property "$.message" contains a user friendly text

  @device_data_volume_checkDataVolume_401.03_malformed_access_token
  Scenario: Malformed access token
    Given the header "Authorization" is set to a malformed token
    And the request body is set to a valid request body
    When the request "checkDataVolume" is sent
    Then the response status code is 401
    And the response header "Content-Type" is "application/json"
    And the response property "$.status" is 401
    And the response property "$.code" is "UNAUTHENTICATED"
    And the response property "$.message" contains a user friendly text

#################
# Error code 403
#################

  @device_data_volume_checkDataVolume_403.01_permission_denied
  Scenario: OAuth2 token access does not have the required scope
    Given header "Authorization" set to an access token not including scope "device-data-volume:read"
    And the request body is set to a valid request body
    When the request "checkDataVolume" is sent
    Then the response status code is 403
    And the response property "$.status" is 403
    And the response property "$.code" is "PERMISSION_DENIED"
    And the response property "$.message" contains a user friendly text

#################
# Error code 429
#################

  @device_data_volume_check_429.01_Too_Many_Requests
  #To test this scenario environment has to be configured to reject requests reaching the threshold limit set.
  Scenario: Request is rejected due to threshold policy
    Given a valid request for "checkDataVolume"
    And the header "Authorization" is set to a valid access token
    And the threshold of requests has been reached
    When the request "checkDataVolume" is sent
    Then the response status code is 429
    And the response property "$.status" is 429
    And the response property "$.code" is "TOO_MANY_REQUESTS"
    And the response property "$.message" contains a user friendly text

  @device_data_volume_check_429.02_Quota_Exceeded
  #To test this scenario environment has to be configured to reject requests reaching the allocated quota.
  Scenario: Request is rejected due to API consumer quota being reached
    Given a valid request for "checkDataVolume"
    And the header "Authorization" is set to a valid access token
    And the API consumer allocated quota of requests has been reached
    When the request "checkDataVolume" is sent
    Then the response status code is 429
    And the response property "$.status" is 429
    And the response property "$.code" is "QUOTA_EXCEEDED"
    And the response property "$.message" contains a user friendly text
