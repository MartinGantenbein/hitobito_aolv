# Core customizations

This documents the person views and the person and role permission overrides,
not a complete inventory of all AOLV customizations.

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

### Person model and member permissions

[`Aolv::Person`](../app/models/aolv/person.rb) adds `title` to public and used
attributes and prefixes it to names except in list and print-list formats.
It is prepended to the core person model.

[`Role::Member`](../app/models/role/member.rb), also inherited by external
members, declares `group_read` as role-type metadata but grants it to a role
instance only when its person has 2FA enabled. The check requires
TOTP and a registered secret; other 2FA methods are not automatically accepted.
The grant is scoped to the role's group. 2FA activation is not proof that a
session or OAuth token completed a second-factor challenge.

Member and external-member roles also grant `household_read`, independently of
2FA. It permits reading people with the same nonempty household key, including
the person details and messages available with `group_read`, but does not grant
full-read, editing or household-management permissions.
Core synchronizes address changes across the household.

[`Aolv::PersonAbility`](../app/abilities/aolv/person_ability.rb) adds the
instance abilities, and [`Aolv::PersonReadables`](../app/abilities/aolv/person_readables.rb)
adds the corresponding SQL scopes for person and detail reads, but not full reads.
The scope includes people accessible through other permissions and respects
group and ended-role restrictions.
The group-specific scope mirrors core's group-read and visibility conditions;
review those conditions when upgrading core.
[`Aolv::UserContext`](../app/abilities/aolv/user_context.rb) loads household
person IDs once per ability context, including for partially selected people.
Ability contexts are snapshots; construct a new ability after household changes.

The person permission check uses instance grants for member roles and
class grants for other roles. Group-based authorization also consumes instance
grants. Core caches group permissions on the person object, so after a 2FA
state change a fresh person is needed for updated group-based authorization.
Already constructed ability objects are not refreshed.

2FA permission checks require both the authentication method and registered
secret fields to be selected. They raise `ActiveModel::MissingAttributeError`
for partially selected people without these fields.

[Administrator](../app/models/role/administrator.rb),
[leader](../app/models/role/leader.rb) and
[treasurer](../app/models/role/treasurer.rb) roles use core's role-enforced 2FA
at normal login.
The root-group administrator has a `layer_full` override. The special root
account is exempt from core's role enforcement.

### OAuth role claims

[`Aolv::RoleDecorator`](../app/decorators/aolv/role_decorator.rb) is prepended
to the core role decorator. The per-user `with_roles` claim reports each role
instance's grants, so member `group_read` follows 2FA activation. Role-type
metadata is class-based and static. `household_read` is independent of 2FA.
Claims describe role grants rather than every effective ability or session-level
authentication proof.

## Core upgrade checklist

1. Compare upstream changes for the profile override and both form hooks.
   Review their surrounding templates, called partials, helpers, permission
   checks and hook locals as well.
2. Incorporate upstream changes while preserving the intentional AOLV differences.
   Do not assume that an unchanged wagon file is compatible with a changed core.
3. Prefer a supported extension hook over a complete template override when it
   preserves the required behavior. Keep the concise purpose note on any remaining
   override.
4. Review core role permissions, person group caching, 2FA registration and login,
   ability scopes, OAuth role serialization and export authorization. Check
   partially selected people and query counts.
5. Prepare the wagon's isolated test database according to the development setup
   and run the focused specs below. Exercise registration flows separately
   when rendering contexts or partial lookup changes. The controller regression
   below renders the external event-registration form but does not cover every
   registration flow.
6. Update this documentation and the focused specs for any changed customization
   or compatibility requirement.

From the wagon directory:

```bash
bundle exec rspec \
  spec/views/people/_attrs.html.haml_spec.rb \
  spec/views/people/_fields.html.haml_spec.rb \
  spec/views/roles/_person_fields.html.haml_spec.rb \
  spec/controllers/event/register_controller_spec.rb \
  spec/abilities/household_read_spec.rb \
  spec/abilities/member_two_factor_permissions_spec.rb \
  spec/abilities/privileged_role_permissions_spec.rb \
  spec/controllers/role_two_factor_sessions_spec.rb \
  spec/requests/household_read_spec.rb \
  spec/requests/member_two_factor_oauth_spec.rb \
  spec/jobs/member_two_factor_export_spec.rb
```

These specs check that the profile retains core content without qualifications
and that both person forms include each AOLV field once in the intended order.
The registration check verifies its separate core fields without AOLV person-form
inputs. These checks supplement upstream comparison; passing specs alone do not
prove full core compatibility.

The permission specs cover member and external-member grants, login enforcement,
OAuth access and claims, group scopes, query counts and export authorization.
