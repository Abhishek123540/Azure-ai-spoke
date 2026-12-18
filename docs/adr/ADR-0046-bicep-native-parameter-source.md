# ADR-0046: Use native Bicep parameters for Bicep deployments

**Status:** Accepted locally

## Context

Operators need one editable Bicep parameter declaration for azd provisioning.
The application lifecycle also requires derived topology, verified group
bindings, retained image references and preflight inputs. Existing deployments
depend on these behaviors. Terraform has its own parameter preparation path.

## Decision

Use `infra/bicep/main.bicepparam` as the source for the default Bicep provider.
Use the Bicep compiler to evaluate expressions and synchronize lifecycle
settings with the selected azd environment. Compose the native application
inputs with the shared resolver. The pre-provision hooks generate
`infra/bicep/azd.bicepparam` for azd and a local diagnostic snapshot for checks.
Keep secure values in their existing environment or Key Vault references.

Using the editable file directly as azd's deployment input would require
the operator to maintain every derived application setting and retained
image binding. Continuing to generate the editable file from JSON would
require the second declaration. The separate composed input preserves the
application lifecycle and the operator's edits.

## Adoption and verification

Run provisioning from the root after updating the editable file. The hooks
restore Git visibility of the editable file and hide the generated seed.
Existing Terraform and custom provider selection continues through its
existing source path. Preserve environment and resource group bindings
when adopting the Bicep declaration on a previously provisioned environment.
Verify compilation with the root JSON absent, native parameter type fidelity,
and both pre-provision hook paths with mocked Azure boundaries. Run one azd
provisioning operation per checkout. Revisit the generated input arrangement
when azd provides a dedicated pre-hook parameter compilation mechanism.
