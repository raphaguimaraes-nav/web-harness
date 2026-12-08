# Stack

This file is read when a project is created or when something new is scaffolded, not on every task. Nothing links to it from `AGENTS.md` on purpose: an agent reading the repo deduces the stack from the nearest sibling file, and a stack list in the daily context is a list that goes stale while everyone keeps trusting it.

One choice per slot. No alternatives, because a document that says "zustand or redux" has decided nothing and reopens the argument in every project.

The split below matters. `AGENTS.md` says to build what the task needs and nothing beyond it, so a slot listed as conditional stays empty until its condition is true.

## From the first commit

| slot | choice | why |
|---|---|---|
| framework | Next.js, App Router | the routing and the server boundary are the ones these apps already ship |
| language | TypeScript | the boundary parse below is a type, not a comment |
| architecture | one feature folder split into domain, application, infrastructure, and presentation | the layer boundary is what makes a use case testable without a page |
| state | Zustand | the screen reads a store. A use case writes through the repository, not through a component |
| dependency injection | Awilix, one container, registration split by layer | the container is reached from registration only. A use case takes its dependencies as the arguments of a `make` factory |
| http | axios | one client, interceptors for auth and logging, call sites stay on the repository |
| validation | Zod, at the boundary | loose input is parsed once, where it enters, into a type the rest of the code cannot misuse |
| forms | react-hook-form | form state stays in the form. It does not become a second store |
| i18n | next-intl | copy lives in the message files. A component does not hardcode a string a translator has to find later |
| styles | vanilla-extract | one `*.css.ts` next to the component, imported as `import * as styles` |
| unit and component tests | Jest and Testing Library, colocated with the file | the test that would fail is next to the change |
| end-to-end tests | Cypress | a flow through the running app. The runner and the base URL live in `.agents/project.md` |
| queries | Testing Library role and accessible name, plus the test id the repo already uses | the convention in `.agents/project.md` wins when the two disagree |

## When the condition is true, not before

| slot | choice | add it when |
|---|---|---|
| feature flag | read at the edge, default recorded in `.agents/facts.md` | a behavior ships while the old one still has to keep working |
| use case | one `make` factory per action | the action is more than a forward to the repository. A factory that only forwards is a file the reviewer has to open to learn it does nothing |

## Rules that only exist to make the app testable

**Parse at the boundary.** A request, a response, and a search param are validated with Zod where they enter. The rest of the code receives the parsed type.

**A failed use case is a typed error, not a swallowed catch.** The factory catches, wraps the failure in the error class for that action, records the failed status somewhere the screen already reads, and logs. It does not continue as if the write had succeeded.

**The presentation layer never sees a payload.** The repository maps the response once. A component that receives the wire type breaks when a key is renamed, and a component test then has to know the JSON.

**End-to-end flows use the selector in `.agents/project.md`.** A flow that matches marketing copy breaks on the next wording change, and the failure reads like a broken feature.

## Testing

Tests sit next to the file they cover. Mocks are built inside each test, never shared through `beforeEach` or a module-level variable, because a shared mock makes a failure depend on the order the tests ran in.

Name the thing under test after itself: `orderRepository`, not `sut`. Name the result after the call: `priceResult`.

Test descriptions read `should <outcome> when <condition>`.

## Good and bad

### Dependencies arrive through the factory

```ts
// bad
export const makeSubmitOrder = () => async (orderId: string) => {
  const orderRepository = container.resolve(OrderRepository)
  return orderRepository.submit(orderId)
}

// good
export const makeSubmitOrder =
  ({ orderRepository }: { orderRepository: OrderRepository }) =>
  async (orderId: string) => {
    return orderRepository.submit(orderId)
  }
```

The factory arguments are the only honest list of what the action needs. A container call inside the body hides it, and a test that wants one action now has to register the whole graph to build it. The container belongs in registration, nowhere else.

### A failed write is not reported as success

```ts
// bad
try {
  await orderRepository.submit(order)
} catch {
  // keep going
}
setStatus(SUCCEEDED)

// good
try {
  await orderRepository.submit(order)
  setStatus(SUCCEEDED)
} catch (error) {
  const submitError = new SubmitOrderError(error)
  setStatus(FAILED, submitError)
}
```

The first one tells the screen the order was placed. The kitchen never sees it.

### The presentation layer never sees a payload

```ts
// bad
const response = await api.fetchOrder(orderId)
setOrder(response.data)

// good
const order = await orderRepository.orderById(orderId)
setOrder(order)
```

`response.data` is shaped by whoever owns the endpoint. Putting it in the store makes the next server rename a UI change.

### Flows match the stable selector

```ts
// bad
cy.contains('Add to order').click()

// good
cy.findByRole('button', { name: 'Add to order' }).click()
```

Use the convention `.agents/project.md` records. A role and an accessible name survive a layout change. A test id is the fallback when the element has no accessible name. Visible marketing copy with no role is the one that breaks when the wording changes.

### Every test builds its own mocks

```ts
// bad
let orderRepository: MockOrderRepository
beforeEach(() => {
  orderRepository = new MockOrderRepository()
})

// good
it('should record FAILED when the price update throws', async () => {
  const orderRepository = new MockOrderRepository()
  // ...
})
```

A shared mock carries its stubs into the next test, so a failure starts depending on the order the tests ran in.
