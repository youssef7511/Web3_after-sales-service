// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

/**
 * @title CustomerServiceTracker
 * @dev Contrat pour le suivi des services client et services après-vente
 */
contract CustomerServiceTracker {
    // Structure pour les demandes de service
    struct ServiceRequest {
        uint256 id;
        address client;
        string productId;
        string description;
        uint256 creationTime;
        uint256 resolutionTime;
        RequestStatus status;
        string resolution;
        address[] assignedAgents;
        Feedback feedback;
    }

    // Structure pour les retours d'expérience client
    struct Feedback {
        uint8 rating; // De 1 à 5
        string comment;
        bool submitted;
    }

    // Statuts possibles d'une demande
    enum RequestStatus {
        Created,
        InProgress,
        Resolved,
        Closed,
        Escalated
    }

    // Variables d'état
    uint256 private requestIdCounter;
    mapping(uint256 => ServiceRequest) public serviceRequests;
    mapping(address => uint256[]) public clientRequests;
    mapping(address => uint256[]) public agentAssignments;
    mapping(address => bool) public authorizedAgents;
    mapping(string => uint256[]) public productServiceHistory;
    
    address public owner;
    
    // Événements
    event RequestCreated(uint256 indexed requestId, address indexed client, string productId);
    event RequestStatusUpdated(uint256 indexed requestId, RequestStatus newStatus);
    event AgentAssigned(uint256 indexed requestId, address indexed agent);
    event ResolutionProvided(uint256 indexed requestId, string resolution);
    event FeedbackSubmitted(uint256 indexed requestId, uint8 rating);
    event AgentAuthorized(address indexed agent, bool status);

    // Modificateurs
    modifier onlyOwner() {
        require(msg.sender == owner, "Seul le proprietaire peut executer cette fonction");
        _;
    }
    
    modifier onlyAuthorizedAgent() {
        require(authorizedAgents[msg.sender] || msg.sender == owner, "Agent non autorise");
        _;
    }
    
    modifier onlyClientOfRequest(uint256 _requestId) {
        require(serviceRequests[_requestId].client == msg.sender, "Seul le client de cette demande peut executer cette fonction");
        _;
    }
    
    modifier requestExists(uint256 _requestId) {
        require(_requestId > 0 && _requestId <= requestIdCounter, "La demande n'existe pas");
        _;
    }

    constructor() {
        owner = msg.sender;
        requestIdCounter = 1;
        authorizedAgents[msg.sender] = true; // Le propriétaire est automatiquement un agent autorisé
    }

    /**
     * @dev Crée une nouvelle demande de service
     */
    function createServiceRequest(string memory _productId, string memory _description) public returns (uint256) {
        uint256 newRequestId = requestIdCounter;
        
        address[] memory emptyAgentArray = new address[](0);
        
        Feedback memory emptyFeedback = Feedback({
            rating: 0,
            comment: "",
            submitted: false
        });
        
        ServiceRequest memory newRequest = ServiceRequest({
            id: newRequestId,
            client: msg.sender,
            productId: _productId,
            description: _description,
            creationTime: block.timestamp,
            resolutionTime: 0,
            status: RequestStatus.Created,
            resolution: "",
            assignedAgents: emptyAgentArray,
            feedback: emptyFeedback
        });
        
        serviceRequests[newRequestId] = newRequest;
        clientRequests[msg.sender].push(newRequestId);
        productServiceHistory[_productId].push(newRequestId);
        
        requestIdCounter++;
        
        emit RequestCreated(newRequestId, msg.sender, _productId);
        return newRequestId;
    }

    /**
     * @dev Met à jour le statut d'une demande
     */
    function updateRequestStatus(uint256 _requestId, RequestStatus _newStatus) public 
        onlyAuthorizedAgent 
        requestExists(_requestId)
    {
        ServiceRequest storage request = serviceRequests[_requestId];
        request.status = _newStatus;
        
        if (_newStatus == RequestStatus.Resolved) {
            request.resolutionTime = block.timestamp;
        }
        
        emit RequestStatusUpdated(_requestId, _newStatus);
    }

    /**
     * @dev Assigne un agent à une demande
     */
    function assignAgentToRequest(uint256 _requestId, address _agent) public 
        onlyAuthorizedAgent 
        requestExists(_requestId)
    {
        require(authorizedAgents[_agent], "L'adresse fournie n'est pas un agent autorise");
        
        ServiceRequest storage request = serviceRequests[_requestId];
        
        // Vérifier que l'agent n'est pas déjà assigné
        bool alreadyAssigned = false;
        for (uint i = 0; i < request.assignedAgents.length; i++) {
            if (request.assignedAgents[i] == _agent) {
                alreadyAssigned = true;
                break;
            }
        }
        
        if (!alreadyAssigned) {
            request.assignedAgents.push(_agent);
            agentAssignments[_agent].push(_requestId);
            emit AgentAssigned(_requestId, _agent);
        }
    }

    /**
     * @dev Fournit une résolution à une demande
     */
    function provideResolution(uint256 _requestId, string memory _resolution) public 
        onlyAuthorizedAgent 
        requestExists(_requestId)
    {
        ServiceRequest storage request = serviceRequests[_requestId];
        request.resolution = _resolution;
        request.status = RequestStatus.Resolved;
        request.resolutionTime = block.timestamp;
        
        emit ResolutionProvided(_requestId, _resolution);
        emit RequestStatusUpdated(_requestId, RequestStatus.Resolved);
    }

    /**
     * @dev Permet au client de soumettre un retour d'expérience
     */
    function submitFeedback(uint256 _requestId, uint8 _rating, string memory _comment) public 
        onlyClientOfRequest(_requestId) 
        requestExists(_requestId)
    {
        require(_rating > 0 && _rating <= 5, "La note doit etre entre 1 et 5");
        require(serviceRequests[_requestId].status == RequestStatus.Resolved, "La demande doit etre resolue avant de soumettre un retour");
        require(!serviceRequests[_requestId].feedback.submitted, "Un retour a deja ete soumis");
        
        ServiceRequest storage request = serviceRequests[_requestId];
        request.feedback = Feedback({
            rating: _rating,
            comment: _comment,
            submitted: true
        });
        
        request.status = RequestStatus.Closed;
        
        emit FeedbackSubmitted(_requestId, _rating);
        emit RequestStatusUpdated(_requestId, RequestStatus.Closed);
    }

    /**
     * @dev Escalade une demande de service
     */
    function escalateRequest(uint256 _requestId, string memory _reason) public 
        requestExists(_requestId)
    {
        ServiceRequest storage request = serviceRequests[_requestId];
        
        // Soit le client, soit un agent autorisé peut escalader une demande
        require(msg.sender == request.client || authorizedAgents[msg.sender], 
                "Seul le client ou un agent autorise peut escalader une demande");
        
        request.status = RequestStatus.Escalated;
        
        // Ajouter la raison à la description
        request.description = string(abi.encodePacked(request.description, " [ESCALADE: ", _reason, "]"));
        
        emit RequestStatusUpdated(_requestId, RequestStatus.Escalated);
    }

    /**
     * @dev Gestion des agents autorisés
     */
    function setAgentAuthorization(address _agent, bool _isAuthorized) public onlyOwner {
        authorizedAgents[_agent] = _isAuthorized;
        emit AgentAuthorized(_agent, _isAuthorized);
    }

    // Fonctions de consultation

    function getServiceRequest(uint256 _requestId) public view 
        requestExists(_requestId) 
        returns (
            uint256 id,
            address client,
            string memory productId,
            string memory description,
            uint256 creationTime,
            uint256 resolutionTime,
            RequestStatus status,
            string memory resolution
        ) 
    {
        ServiceRequest storage request = serviceRequests[_requestId];
        return (
            request.id,
            request.client,
            request.productId,
            request.description,
            request.creationTime,
            request.resolutionTime,
            request.status,
            request.resolution
        );
    }

    function getRequestFeedback(uint256 _requestId) public view 
        requestExists(_requestId) 
        returns (uint8 rating, string memory comment, bool submitted) 
    {
        Feedback storage feedback = serviceRequests[_requestId].feedback;
        return (feedback.rating, feedback.comment, feedback.submitted);
    }

    function getClientRequests(address _client) public view returns (uint256[] memory) {
        return clientRequests[_client];
    }

    function getAgentAssignments(address _agent) public view returns (uint256[] memory) {
        return agentAssignments[_agent];
    }

    function getProductServiceHistory(string memory _productId) public view returns (uint256[] memory) {
        return productServiceHistory[_productId];
    }

    function getRequestAssignedAgents(uint256 _requestId) public view 
        requestExists(_requestId) 
        returns (address[] memory) 
    {
        return serviceRequests[_requestId].assignedAgents;
    }

    function getRequestCount() public view returns (uint256) {
        return requestIdCounter - 1;
    }
}