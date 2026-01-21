# Customer Support Ticket Management System Contract

## Overview

This is a decentralized smart contract written in Clarity for the Stacks blockchain that provides comprehensive customer support ticket management functionality. The system enables end-to-end support operations including ticket lifecycle management, agent assignment, SLA tracking, escalation workflows, customer satisfaction ratings, and a self-service knowledge base.

## Features

### Core Ticket Management
- Create support tickets with customizable priority levels
- Track ticket status through the complete lifecycle
- Assign tickets to support agents
- Update ticket status and priority
- Close resolved tickets
- Add messages to ticket conversations

### Agent Management
- Register support agents with profiles
- Track agent performance metrics
- Monitor agent workload and assigned tickets
- Toggle agent active/inactive status
- Calculate average customer satisfaction ratings

### SLA Tracking
- Automatic SLA deadline calculation based on priority
- Track first response time
- Monitor resolution deadlines
- Flag SLA violations
- Priority-based response and resolution timeframes

### Escalation System
- Escalate tickets requiring urgent attention
- Automatic priority elevation to critical
- Track escalation reasons and resolution
- Escalation history management

### Customer Satisfaction
- Five-point rating system for closed tickets
- Track customer feedback per ticket
- Calculate agent average ratings
- Maintain agent performance statistics

### Knowledge Base
- Publish help articles by agents and administrators
- Categorize articles for easy discovery
- Track article views and engagement
- Vote on article helpfulness
- Self-service resource library

## Status Workflow

Tickets progress through the following status values:

1. **Open** - Newly created ticket awaiting assignment
2. **In Progress** - Ticket assigned to an agent and being worked on
3. **Resolved** - Issue has been resolved, awaiting customer confirmation
4. **Closed** - Ticket closed after resolution confirmation

## Priority Levels

The system supports four priority levels that determine SLA timeframes:

- **Low** - 48 hour response, 120 hour resolution
- **Medium** - 24 hour response, 72 hour resolution
- **High** - 12 hour response, 48 hour resolution
- **Critical** - 6 hour response, 24 hour resolution

## Contract Functions

### Public Functions

#### Agent Management

**register-agent**
```clarity
(register-agent (agent-name (string-ascii 50)))
```
Registers a new support agent. Only contract administrator can call this function.

**toggle-agent-status**
```clarity
(toggle-agent-status (agent-principal principal))
```
Toggles an agent's active/inactive status. Administrator only.

#### Ticket Operations

**create-ticket**
```clarity
(create-ticket (title (string-ascii 100)) (description (string-ascii 500)) (priority uint))
```
Creates a new support ticket. Any user can create tickets.

**assign-ticket**
```clarity
(assign-ticket (ticket-id uint) (agent principal))
```
Assigns a ticket to a specific agent. Administrator only.

**update-ticket-status**
```clarity
(update-ticket-status (ticket-id uint) (new-status uint))
```
Updates the status of a ticket. Can be called by customer, assigned agent, or administrator.

**close-ticket**
```clarity
(close-ticket (ticket-id uint))
```
Closes a resolved ticket. Can be called by customer or administrator.

**change-ticket-priority**
```clarity
(change-ticket-priority (ticket-id uint) (new-priority uint))
```
Changes the priority level of an open ticket. Agent or administrator only.

**rate-ticket**
```clarity
(rate-ticket (ticket-id uint) (rating-value uint))
```
Rates a closed ticket on a scale of 1-5. Customer only, one rating per ticket.

#### Communication

**add-message**
```clarity
(add-message (ticket-id uint) (message-text (string-ascii 500)))
```
Adds a message to the ticket conversation. Customer, assigned agent, or administrator.

#### Escalation

**escalate-ticket**
```clarity
(escalate-ticket (ticket-id uint) (escalation-reason (string-ascii 300)))
```
Escalates a ticket to critical priority. Customer or assigned agent only.

**resolve-escalation**
```clarity
(resolve-escalation (ticket-id uint))
```
Marks an escalation as resolved. Administrator only.

#### Knowledge Base

**publish-article**
```clarity
(publish-article (title (string-ascii 100)) (content (string-ascii 1000)) (category (string-ascii 50)))
```
Publishes a new knowledge base article. Agents and administrators only.

**view-article**
```clarity
(view-article (article-id uint))
```
Increments view count for an article. Any user.

**vote-helpful**
```clarity
(vote-helpful (article-id uint))
```
Votes an article as helpful. Any user.

#### SLA Management

**check-sla-compliance**
```clarity
(check-sla-compliance (ticket-id uint))
```
Checks and updates SLA violation status for a ticket. Any user.

### Read-Only Functions

- `get-ticket` - Retrieve ticket information
- `get-agent` - Retrieve agent profile
- `get-customer-tickets` - Get list of customer's tickets
- `get-agent-workload` - Get list of agent's assigned tickets
- `get-ticket-count` - Get total number of tickets
- `is-agent` - Check if principal is an agent
- `is-contract-owner` - Check if principal is contract administrator
- `get-ticket-messages` - Retrieve ticket conversation
- `get-escalation` - Retrieve escalation information
- `get-article` - Retrieve knowledge base article
- `get-sla-metrics` - Retrieve SLA tracking data
- `get-article-count` - Get total number of articles

## Error Codes

- `u100` - Unauthorized access
- `u101` - Ticket not found
- `u102` - Invalid status
- `u103` - Ticket already closed
- `u104` - Agent not found
- `u105` - Invalid priority
- `u106` - Ticket already assigned
- `u107` - Invalid rating
- `u108` - Ticket not closed
- `u109` - Already rated
- `u110` - Invalid escalation
- `u111` - Ticket not assigned
- `u112` - No response yet
- `u113` - Invalid response index
- `u114` - Invalid input

## Data Structures

### Ticket
```clarity
{
    customer: principal,
    assigned-to: (optional principal),
    title: (string-ascii 100),
    description: (string-ascii 500),
    status: uint,
    priority: uint,
    created-at: uint,
    updated-at: uint,
    resolved-at: (optional uint),
    rating: (optional uint)
}
```

### Agent
```clarity
{
    id: uint,
    name: (string-ascii 50),
    active: bool,
    tickets-resolved: uint,
    average-rating: uint,
    rating-count: uint
}
```

### Message
```clarity
{
    author: principal,
    content: (string-ascii 500),
    timestamp: uint,
    from-agent: bool
}
```

### Escalation
```clarity
{
    ticket-id: uint,
    requested-by: principal,
    reason: (string-ascii 300),
    created-at: uint,
    resolved: bool,
    resolved-at: (optional uint)
}
```

### Article
```clarity
{
    id: uint,
    title: (string-ascii 100),
    content: (string-ascii 1000),
    category: (string-ascii 50),
    author: principal,
    published-at: uint,
    views: uint,
    helpful-votes: uint
}
```

### SLA Tracking
```clarity
{
    response-due: uint,
    resolution-due: uint,
    first-response: (optional uint),
    violated: bool
}
```

## Usage Example

### Creating a Ticket
```clarity
(contract-call? .support-system create-ticket 
    "Unable to login" 
    "I cannot access my account after password reset" 
    u2)
```

### Assigning to Agent
```clarity
(contract-call? .support-system assign-ticket 
    u1 
    'ST1AGENT123...)
```

### Adding a Response
```clarity
(contract-call? .support-system add-message 
    u1 
    "Please try clearing your browser cache and attempting login again")
```

### Rating a Ticket
```clarity
(contract-call? .support-system rate-ticket 
    u1 
    u5)
```

## Deployment

Deploy this contract to the Stacks blockchain using Clarinet or the Stacks CLI. The deploying principal will be set as the contract administrator with full administrative privileges.

## Security Considerations

- Only the contract administrator can register agents and perform administrative functions
- Customers can only interact with their own tickets
- Agents can only modify tickets assigned to them
- All input strings are validated for length constraints
- Status transitions follow defined workflow rules
- Ratings can only be submitted once per ticket after closure

## Limitations

- Maximum 100 tickets per customer
- Maximum 100 tickets per agent
- Maximum 50 messages per ticket conversation
- String length constraints on all text inputs
- Block height is used as timestamp (not human-readable dates)