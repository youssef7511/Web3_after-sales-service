# Web3_after-sales-service
# Customer Service Tracker

A blockchain-based customer service and after-sales support tracking system built with Solidity.

## Overview

CustomerServiceTracker is a smart contract that provides transparent and immutable tracking of customer service requests. It enables customers to submit service requests, agents to manage and resolve them, and maintains a complete history of all interactions on the blockchain.

## Key Features

### 🎫 Service Request Management
- Customers can create service requests for products
- Each request is assigned a unique ID and timestamp
- Requests track their full lifecycle from creation to closure

### 👥 Multi-Agent Support
- Owner can authorize multiple service agents
- Agents can be assigned to specific requests
- Multiple agents can collaborate on a single request

### 📊 Request Status Tracking
Requests progress through five distinct states:
- **Created**: Initial submission by customer
- **InProgress**: Agent is actively working on the issue
- **Resolved**: Solution has been provided
- **Closed**: Customer feedback submitted, request complete
- **Escalated**: Issue requires higher-level intervention

### ⭐ Customer Feedback System
- Customers can rate resolved requests (1-5 stars)
- Written comments can be included with ratings
- Feedback is permanently recorded on-chain

### 📈 Historical Analytics
- Track all service requests by customer address
- View service history for specific products
- Monitor agent workload and assignments

## Smart Contract Structure

### Data Structures

**ServiceRequest**
```
- id: Unique identifier
- client: Customer's address
- productId: Product identifier
- description: Issue description
- creationTime: Timestamp of creation
- resolutionTime: Timestamp of resolution
- status: Current request status
- resolution: Solution provided by agent
- assignedAgents: List of agents working on request
- feedback: Customer satisfaction rating
```

**Feedback**
```
- rating: 1-5 star rating
- comment: Written feedback
- submitted: Whether feedback has been provided
```

## Main Functions

### For Customers

**createServiceRequest(productId, description)**
- Creates a new service request
- Returns the request ID
- Emits `RequestCreated` event

**submitFeedback(requestId, rating, comment)**
- Rate a resolved request (1-5 stars)
- Closes the request after feedback
- Can only be called once per request

**escalateRequest(requestId, reason)**
- Escalate an unresolved issue
- Adds escalation reason to description
- Changes status to Escalated

### For Agents

**updateRequestStatus(requestId, newStatus)**
- Update the status of a request
- Automatically sets resolution time when marked as Resolved

**assignAgentToRequest(requestId, agent)**
- Assign an authorized agent to a request
- Prevents duplicate assignments
- Emits `AgentAssigned` event

**provideResolution(requestId, resolution)**
- Record the solution to a request
- Automatically marks as Resolved
- Sets resolution timestamp

### For Owner

**setAgentAuthorization(agent, isAuthorized)**
- Authorize or revoke agent permissions
- Owner is automatically authorized
- Emits `AgentAuthorized` event

### View Functions

- `getServiceRequest(requestId)`: Get complete request details
- `getRequestFeedback(requestId)`: Get feedback for a request
- `getClientRequests(client)`: Get all requests by a customer
- `getAgentAssignments(agent)`: Get all requests assigned to an agent
- `getProductServiceHistory(productId)`: Get service history for a product
- `getRequestAssignedAgents(requestId)`: Get agents assigned to a request
- `getRequestCount()`: Get total number of requests

## Events

The contract emits the following events for tracking:
- `RequestCreated`: New service request submitted
- `RequestStatusUpdated`: Status change occurred
- `AgentAssigned`: Agent assigned to request
- `ResolutionProvided`: Solution recorded
- `FeedbackSubmitted`: Customer feedback received
- `AgentAuthorized`: Agent authorization changed

## Security Features

### Access Control
- **onlyOwner**: Restricts certain functions to contract owner
- **onlyAuthorizedAgent**: Ensures only authorized agents can perform actions
- **onlyClientOfRequest**: Ensures customers can only modify their own requests
- **requestExists**: Validates request ID before operations

### Data Integrity
- All timestamps are recorded using `block.timestamp`
- Feedback can only be submitted once per request
- Agents cannot be assigned multiple times to same request
- Ratings are validated to be between 1-5

## Use Cases

1. **E-commerce After-Sales**: Track product returns, repairs, and replacements
2. **Technical Support**: Manage IT support tickets with transparent SLAs
3. **Customer Complaints**: Auditable complaint handling process
4. **Warranty Management**: Track warranty claims and resolutions
5. **Service Level Agreements**: Prove compliance with response times

## Deployment

1. Deploy the contract to your chosen Ethereum network
2. Owner address is automatically set to deployer
3. Owner is automatically authorized as an agent
4. Use `setAgentAuthorization()` to add additional agents

## Example Workflow

1. Customer calls `createServiceRequest("PROD-123", "Product not working")`
2. Agent calls `assignAgentToRequest(1, agentAddress)`
3. Agent calls `updateRequestStatus(1, InProgress)`
4. Agent calls `provideResolution(1, "Replaced faulty component")`
5. Customer calls `submitFeedback(1, 5, "Excellent service!")`
6. Request is now Closed with feedback recorded

## License

MIT License - See contract header for details

## Version

Solidity ^0.8.19
