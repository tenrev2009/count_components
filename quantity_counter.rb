# Plugin SketchUp - Compteur de Quantités
# Ajoute un attribut "Qté" à chaque instance de composant
# avec le nombre total de copies de ce composant dans le modèle

require 'sketchup.rb'

module QuantityCounter
  
  # Méthode principale qui compte et attribue les quantités
  def self.update_quantities
    model = Sketchup.active_model
    
    # Dictionnaire pour compter les instances par définition
    definition_counts = Hash.new(0)
    all_instances = []
    
    # Parcourir toutes les entités du modèle (récursivement)
    count_instances(model.entities, definition_counts, all_instances)
    
    if all_instances.empty?
      UI.messagebox("Aucun composant trouvé dans le modèle.\n\nVérifiez que vous avez bien des COMPOSANTS (pas des groupes).")
      return
    end
    
    # Démarrer une opération pour l'annulation
    model.start_operation('Mise à jour des quantités', true)
    
    begin
      updated_count = 0
      
      # Mettre à jour chaque instance avec sa quantité
      all_instances.each do |instance|
        next unless instance.valid?
        
        definition = instance.definition
        quantity = definition_counts[definition]
        
        # Écrire dans le champ Description standard des Dynamic Components
        dict_def = definition.attribute_dictionary('dynamic_attributes', true)
        dict_inst = instance.attribute_dictionary('dynamic_attributes', true)
        
        # Format : "Qté = 5"
        quantity_text = "Qté = #{quantity}"
        
        # Utiliser "_description" qui est le champ standard
        dict_def['_description'] = quantity_text
        dict_inst['_description'] = quantity_text
        
        # Aussi essayer "description" sans underscore
        dict_def['description'] = quantity_text
        dict_inst['description'] = quantity_text
        
        updated_count += 1
      end
      
      model.commit_operation
      
      # Message de confirmation détaillé
      total_instances = all_instances.length
      unique_definitions = definition_counts.keys.length
      
      # Afficher les détails des composants trouvés
      details = "✅ Quantités mises à jour !\n\n"
      details += "#{updated_count} instances mises à jour\n"
      details += "#{unique_definitions} composants uniques trouvés\n\n"
      details += "Détails par composant :\n"
      
      definition_counts.sort_by { |defn, count| -count }.each do |definition, count|
        name = definition.name.empty? ? "[Sans nom]" : definition.name
        details += "• #{name} : #{count} exemplaire(s)\n"
      end
      
      UI.messagebox(details)
      
      # Test de vérification dans la console
      puts "\n" + "="*50
      puts "VERIFICATION DES ATTRIBUTS"
      puts "="*50
      
      all_instances.first([5, all_instances.length].min).each_with_index do |instance, i|
        puts "\n#{i+1}. Instance de : #{instance.definition.name}"
        puts "   Quantité attendue : #{definition_counts[instance.definition]}"
        
        if instance.attribute_dictionaries
          puts "   Dictionnaires présents : #{instance.attribute_dictionaries.map(&:name).join(', ')}"
          
          qty1 = instance.get_attribute('QuantityInfo', 'Qté')
          qty2 = instance.get_attribute('AttributesDictionary', 'Qté')
          
          puts "   Qté (QuantityInfo) : #{qty1.inspect}"
          puts "   Qté (AttributesDictionary) : #{qty2.inspect}"
        else
          puts "   ⚠️ Aucun dictionnaire d'attributs !"
        end
      end
      puts "="*50 + "\n"
      
    rescue => e
      model.abort_operation
      error_msg = "❌ Erreur lors de la mise à jour :\n\n#{e.message}\n\n"
      error_msg += "Détails techniques :\n#{e.backtrace.first(5).join("\n")}"
      UI.messagebox(error_msg)
    end
  end
  
  # Méthode récursive pour parcourir toutes les entités
  def self.count_instances(entities, definition_counts, all_instances)
    entities.each do |entity|
      begin
        if entity.is_a?(Sketchup::ComponentInstance)
          definition = entity.definition
          
          # Compter cette instance (y compris les composants internes)
          definition_counts[definition] += 1
          all_instances << entity
          
        elsif entity.is_a?(Sketchup::Group)
          # Parcourir récursivement les groupes
          count_instances(entity.entities, definition_counts, all_instances)
        end
      rescue => e
        puts "Erreur sur une entité : #{e.message}"
      end
    end
  end
  
  # Ajouter une entrée de menu
  unless file_loaded?(__FILE__)
    menu = UI.menu('Extensions')
    menu.add_item('Mettre à jour les quantités') {
      self.update_quantities
    }
    file_loaded(__FILE__)
  end
  
end