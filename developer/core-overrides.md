# Person view customizations

This documents the person-profile override and the two person-form extensions,
not a complete inventory of all AOLV customizations.

Source comparison baseline: core **2.11.21**, commit
`7269cbde39f31596683668603d604d0bdeceea7a`, reviewed on 2026-12-24.
This identifies the upstream source reviewed, not the deployed production version.

## Intentional differences

### Person profile

[`app/views/people/_attrs.html.haml`](../app/views/people/_attrs.html.haml)
omits the qualifications section from the person profile. Preserve the other
core sections, permission checks and extension hooks when updating this template.

The template accepts both the grouped-participation and legacy upcoming-event
APIs. Review that compatibility branch when changing the supported core versions.

### Person form

[`app/views/people/_name_fields_aolv.html.haml`](../app/views/people/_name_fields_aolv.html.haml)
adds `title`, `sicard` (SI-card number) and `iban`, in that order, through the
core `name_fields` hook at the end of the name fieldset. The surrounding form
comes from core.

Extensions are discovered in the folder of the template that invokes the hook.
Use qualified paths when sharing partials across view contexts. Event registration
has a separate core contact-data form; it does not include these AOLV inputs.

### Person creation during role assignment

[`app/views/roles/_additional_person_fields_aolv.html.haml`](../app/views/roles/_additional_person_fields_aolv.html.haml)
uses the core `additional_person_fields` hook to render the same inputs after
email and before privacy-policy acceptance. It passes the nested person builder
as `f` to the shared person-form extension using a qualified partial path.
Core supplies the validation messages, person lookup and privacy-policy handling.

## Core upgrade checklist

1. Compare upstream changes between the baseline and target core for the profile
   override and both form hooks. Review their surrounding templates, called
   partials, helpers, permission checks and hook locals as well.
2. Incorporate upstream changes while preserving the intentional AOLV differences.
   Do not assume that an unchanged wagon file is compatible with a changed core.
3. Prefer a supported extension hook over a complete template override when it
   preserves the required behavior. Keep the concise purpose note on any remaining
   override.
4. Prepare the wagon's isolated test database according to the development setup
   and run the focused view specs below. Exercise registration flows separately
   when rendering contexts or partial lookup changes. The controller regression
   below renders the external event-registration form but does not cover every
   registration flow.
5. Record the newly reviewed core tag and commit here, together with any changed
   customization or compatibility requirement.

From the wagon directory:

```bash
bundle exec rspec \
  spec/views/people/_attrs.html.haml_spec.rb \
  spec/views/people/_fields.html.haml_spec.rb \
  spec/views/roles/_person_fields.html.haml_spec.rb \
  spec/controllers/event/register_controller_spec.rb
```

These specs check that the profile retains core content without qualifications
and that both person forms include each AOLV field once in the intended order.
The registration check verifies its separate core fields without AOLV person-form
inputs. These checks supplement upstream comparison; passing specs alone do not
prove full core compatibility.
