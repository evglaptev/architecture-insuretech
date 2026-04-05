# Анализ и проектирование GraphQL API для client-info

## Анализ существующего REST API

### Структура текущего API

**Swagger контракт client-info содержит:**
- `GET /clients/{id}` - получение базовой информации о клиенте
- `GET /clients/{id}/documents` - список документов клиента  
- `GET /clients/{id}/relatives` - информация о родственниках

**Проблемы текущего подхода:**
- Множественные HTTP запросы для получения связанных данных
- Overfetching - получение всех полей объекта даже при необходимости только части
- Underfetching - недостаток данных требует дополнительных запросов
- Высокая нагрузка на сервис из-за увеличения RPS
- Сложность управления версиями API

## GraphQL схема

### Базовые типы

```graphql
type Client {
  id: ID!
  name: String!
  age: Int
  createdAt: DateTime!
  updatedAt: DateTime!
  
  # Связанные данные
  documents: [Document!]!
  relatives: [Relative!]!
  addresses: [Address!]!
  contacts: [Contact!]!
  financialInfo: FinancialInfo
  insuranceHistory: [InsuranceRecord!]!
}

type Document {
  id: ID!
  type: DocumentType!
  number: String!
  issueDate: Date
  expiryDate: Date
  issuedBy: String
  status: DocumentStatus!
  verificationStatus: VerificationStatus
  client: Client!
}

type Relative {
  id: ID!
  name: String!
  age: Int
  relationType: RelationType!
  isEmergencyContact: Boolean!
  isInsuranceBeneficiary: Boolean!
  contacts: [Contact!]!
  client: Client!
}

type Address {
  id: ID!
  type: AddressType!
  country: String!
  region: String
  city: String!
  street: String
  building: String
  apartment: String
  postalCode: String
  isDefault: Boolean!
  client: Client!
}

type Contact {
  id: ID!
  type: ContactType!
  value: String!
  isPrimary: Boolean!
  isVerified: Boolean!
}

type FinancialInfo {
  monthlyIncome: Float
  employmentStatus: EmploymentStatus!
  employer: String
  creditRating: CreditRating
  bankAccounts: [BankAccount!]!
}

type InsuranceRecord {
  id: ID!
  policyType: PolicyType!
  premium: Float!
  status: PolicyStatus!
  insuranceCompany: String!
  startDate: Date!
  endDate: Date
}

# Enums
enum DocumentType {
  PASSPORT
  DRIVER_LICENSE
  MEDICAL_CERTIFICATE
  BIRTH_CERTIFICATE
  MARRIAGE_CERTIFICATE
  INCOME_CERTIFICATE
}

enum DocumentStatus {
  ACTIVE
  EXPIRED
  REVOKED
  PENDING_VERIFICATION
}

enum VerificationStatus {
  VERIFIED
  PENDING
  FAILED
  NOT_REQUIRED
}

enum RelationType {
  SPOUSE
  CHILD
  PARENT
  SIBLING
  GRANDPARENT
  GRANDCHILD
  OTHER
}

enum AddressType {
  HOME
  WORK
  MAILING
  REGISTRATION
}

enum ContactType {
  PHONE
  EMAIL
  MOBILE
  WORK_PHONE
}

enum EmploymentStatus {
  EMPLOYED
  UNEMPLOYED
  SELF_EMPLOYED
  RETIRED
  STUDENT
}

enum CreditRating {
  EXCELLENT
  GOOD
  FAIR
  POOR
  UNKNOWN
}

enum PolicyType {
  LIFE_INSURANCE
  HEALTH_INSURANCE
  AUTO_INSURANCE
  PROPERTY_INSURANCE
  TRAVEL_INSURANCE
}

enum PolicyStatus {
  ACTIVE
  EXPIRED
  CANCELLED
  PENDING
}
```

### Input типы

```graphql
input CreateClientInput {
  name: String!
  age: Int
  contacts: [CreateContactInput!]!
  addresses: [CreateAddressInput!]!
}

input UpdateClientInput {
  id: ID!
  name: String
  age: Int
}

input CreateDocumentInput {
  clientId: ID!
  type: DocumentType!
  number: String!
  issueDate: Date
  expiryDate: Date
  issuedBy: String
}

input CreateRelativeInput {
  clientId: ID!
  name: String!
  age: Int
  relationType: RelationType!
  isEmergencyContact: Boolean = false
  isInsuranceBeneficiary: Boolean = false
  contacts: [CreateContactInput!]!
}

input CreateAddressInput {
  clientId: ID!
  type: AddressType!
  country: String!
  region: String
  city: String!
  street: String
  building: String
  apartment: String
  postalCode: String
  isDefault: Boolean = false
}

input CreateContactInput {
  type: ContactType!
  value: String!
  isPrimary: Boolean = false
}

input ClientFilters {
  name: String
  age: IntRange
  hasActiveDocuments: Boolean
  hasEmergencyContacts: Boolean
}

input IntRange {
  min: Int
  max: Int
}
```

### Queries

```graphql
type Query {
  # Получение клиента по ID
  client(id: ID!): Client
  
  # Поиск клиентов с фильтрацией и пагинацией
  clients(
    filters: ClientFilters
    first: Int = 10
    after: String
    orderBy: ClientOrderBy = NAME_ASC
  ): ClientConnection!
  
  # Поиск документов
  documents(
    clientId: ID
    type: DocumentType
    status: DocumentStatus
    first: Int = 10
    after: String
  ): DocumentConnection!
  
  # Поиск родственников
  relatives(
    clientId: ID
    relationType: RelationType
    isEmergencyContact: Boolean
    first: Int = 10
    after: String
  ): RelativeConnection!
}

enum ClientOrderBy {
  NAME_ASC
  NAME_DESC
  AGE_ASC
  AGE_DESC
  CREATED_AT_ASC
  CREATED_AT_DESC
}
```

### Mutations

```graphql
type Mutation {
  # Создание клиента
  createClient(input: CreateClientInput!): CreateClientPayload!
  
  # Обновление клиента
  updateClient(input: UpdateClientInput!): UpdateClientPayload!
  
  # Удаление клиента
  deleteClient(id: ID!): DeleteClientPayload!
  
  # Добавление документа
  addDocument(input: CreateDocumentInput!): AddDocumentPayload!
  
  # Обновление документа
  updateDocument(id: ID!, input: UpdateDocumentInput!): UpdateDocumentPayload!
  
  # Удаление документа
  deleteDocument(id: ID!): DeleteDocumentPayload!
  
  # Добавление родственника
  addRelative(input: CreateRelativeInput!): AddRelativePayload!
  
  # Обновление родственника
  updateRelative(id: ID!, input: UpdateRelativeInput!): UpdateRelativePayload!
  
  # Удаление родственника
  deleteRelative(id: ID!): DeleteRelativePayload!
}

input UpdateDocumentInput {
  type: DocumentType
  number: String
  issueDate: Date
  expiryDate: Date
  issuedBy: String
  status: DocumentStatus
}

input UpdateRelativeInput {
  name: String
  age: Int
  relationType: RelationType
  isEmergencyContact: Boolean
  isInsuranceBeneficiary: Boolean
}
```

### Payload типы

```graphql
type CreateClientPayload {
  client: Client
  errors: [Error!]!
}

type UpdateClientPayload {
  client: Client
  errors: [Error!]!
}

type DeleteClientPayload {
  success: Boolean!
  errors: [Error!]!
}

type AddDocumentPayload {
  document: Document
  errors: [Error!]!
}

type UpdateDocumentPayload {
  document: Document
  errors: [Error!]!
}

type DeleteDocumentPayload {
  success: Boolean!
  errors: [Error!]!
}

type AddRelativePayload {
  relative: Relative
  errors: [Error!]!
}

type UpdateRelativePayload {
  relative: Relative
  errors: [Error!]!
}

type DeleteRelativePayload {
  success: Boolean!
  errors: [Error!]!
}

type Error {
  message: String!
  code: String!
  field: String
}
```

### Connection типы для пагинации

```graphql
type ClientConnection {
  edges: [ClientEdge!]!
  pageInfo: PageInfo!
  totalCount: Int!
}

type ClientEdge {
  node: Client!
  cursor: String!
}

type DocumentConnection {
  edges: [DocumentEdge!]!
  pageInfo: PageInfo!
  totalCount: Int!
}

type DocumentEdge {
  node: Document!
  cursor: String!
}

type RelativeConnection {
  edges: [RelativeEdge!]!
  pageInfo: PageInfo!
  totalCount: Int!
}

type RelativeEdge {
  node: Relative!
  cursor: String!
}

type PageInfo {
  hasNextPage: Boolean!
  hasPreviousPage: Boolean!
  startCursor: String
  endCursor: String
}
```

## Примеры запросов

### 1. Базовый запрос клиента

```graphql
query GetClient($id: ID!) {
  client(id: $id) {
    id
    name
    age
  }
}
```

**Переменные:**
```json
{
  "id": "123"
}
```

### 2. Комплексный запрос с связанными данными

```graphql
query GetClientWithRelatedData($id: ID!) {
  client(id: $id) {
    id
    name
    age
    
    documents {
      id
      type
      number
      issueDate
      expiryDate
      status
    }
    
    relatives {
      id
      name
      relationType
      isEmergencyContact
    }
    
    addresses {
      id
      type
      city
      street
      building
      isDefault
    }
    
    contacts {
      id
      type
      value
      isPrimary
    }
  }
}
```

### 3. Оптимизированный запрос для ОСАГО

```graphql
query GetClientForOSAGO($id: ID!) {
  client(id: $id) {
    name
    age
    
    documents(type: PASSPORT) {
      number
      issueDate
      expiryDate
    }
    
    documents(type: DRIVER_LICENSE) {
      number
      issueDate
      expiryDate
    }
    
    addresses(type: HOME) {
      country
      region
      city
      street
      building
      apartment
    }
    
    contacts(type: PHONE) {
      value
    }
  }
}
```

### 4. Запрос для страхования жизни

```graphql
query GetClientForLifeInsurance($id: ID!) {
  client(id: $id) {
    id
    name
    age
    
    documents {
      type
      number
      issueDate
      expiryDate
      status
      verificationStatus
    }
    
    relatives(isInsuranceBeneficiary: true) {
      name
      relationType
      age
      contacts {
        type
        value
      }
    }
    
    financialInfo {
      monthlyIncome
      employmentStatus
      employer
      creditRating
    }
    
    insuranceHistory {
      policyType
      premium
      status
      insuranceCompany
    }
  }
}
```

### 5. Поиск клиентов с пагинацией

```graphql
query SearchClients($filters: ClientFilters, $first: Int, $after: String) {
  clients(filters: $filters, first: $first, after: $after) {
    edges {
      node {
        id
        name
        age
        contacts(type: PHONE) {
          value
        }
      }
      cursor
    }
    pageInfo {
      hasNextPage
      hasPreviousPage
      startCursor
      endCursor
    }
    totalCount
  }
}
```

**Переменные:**
```json
{
  "filters": {
    "name": "Иван",
    "hasActiveDocuments": true
  },
  "first": 10,
  "after": "cursor123"
}
```

### 6. Создание клиента

```graphql
mutation CreateClient($input: CreateClientInput!) {
  createClient(input: $input) {
    client {
      id
      name
      age
      createdAt
    }
    errors {
      message
      code
      field
    }
  }
}
```

**Переменные:**
```json
{
  "input": {
    "name": "Иван Петров",
    "age": 35,
    "contacts": [
      {
        "type": "PHONE",
        "value": "+7 900 123-45-67",
        "isPrimary": true
      },
      {
        "type": "EMAIL",
        "value": "ivan@example.com"
      }
    ],
    "addresses": [
      {
        "type": "HOME",
        "country": "Россия",
        "region": "Московская область",
        "city": "Москва",
        "street": "Тверская",
        "building": "10",
        "apartment": "5",
        "postalCode": "125009",
        "isDefault": true
      }
    ]
  }
}
```

### 7. Добавление документа

```graphql
mutation AddDocument($input: CreateDocumentInput!) {
  addDocument(input: $input) {
    document {
      id
      type
      number
      issueDate
      client {
        name
      }
    }
    errors {
      message
      code
      field
    }
  }
}
```

**Переменные:**
```json
{
  "input": {
    "clientId": "123",
    "type": "PASSPORT",
    "number": "1234 567890",
    "issueDate": "2020-01-15",
    "expiryDate": "2030-01-15",
    "issuedBy": "ОУФМС России"
  }
}
```

## Анализ преимуществ GraphQL

### Решение проблем REST API

**Проблема множественных запросов:**
- REST: 3 запроса для получения клиента + документы + родственники
- GraphQL: 1 запрос с точным указанием нужных полей

**Проблема overfetching:**
- REST: получение всех 500 полей клиента даже при необходимости только имени
- GraphQL: запрос только нужных полей, снижение трафика в 10-50 раз

**Проблема underfetching:**
- REST: недостаток данных требует дополнительных запросов
- GraphQL: получение всех связанных данных в одном запросе

### Оптимизация производительности

**Снижение нагрузки на сервис:**
- Уменьшение RPS в 3-5 раз за счет объединения запросов
- Снижение network latency за счет уменьшения количества roundtrips
- Оптимизация трафика за счет точного выбора полей

**Гибкость для разных сценариев:**
- ОСАГО: минимальный набор данных (имя, паспорт, права, адрес)
- Страхование жизни: полная информация включая финансовые данные
- Мобильное приложение: оптимизированные запросы с минимальным трафиком

### Улучшение developer experience

**Типизированная схема:**
- Автокомплит в IDE
- Валидация запросов на этапе разработки
- Автогенерация типов для клиентских приложений

**Introspection:**
- Возможность изучения схемы через GraphQL Playground
- Документация API в реальном времени
- Инструменты для тестирования и отладки

**Эволюция API:**
- Добавление новых полей без breaking changes
- Обратная совместимость при удалении устаревших полей
- Версионирование через депрекацию полей

## Заключение

GraphQL API для client-info решает ключевые проблемы текущего REST API:

1. **Производительность**: снижение RPS и network latency за счет объединения запросов
2. **Эффективность**: точный выбор нужных данных вместо overfetching
3. **Гибкость**: адаптация запросов под конкретные бизнес-сценарии
4. **Масштабируемость**: готовность к росту количества полей и связанных данных
5. **Developer Experience**: улучшенные инструменты разработки и отладки

Предложенная схема покрывает все операции существующего REST API и предоставляет дополнительные возможности для оптимизации взаимодействия между сервисами.
