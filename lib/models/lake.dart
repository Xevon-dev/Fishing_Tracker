class Lake {                      
  final String id;                
  final String name;              
  final String? type;             
  final String? region;           
  final double lat;               
  final double lng;               
  final String? description;      

  const Lake({                    
    required this.id,             
    required this.name,
    required this.lat,
    required this.lng,
    this.type,                    
    this.region,
    this.description,
  });
}

