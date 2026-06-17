//
//  CoreDataRequests.swift
//  TecStore
//
import CoreData

enum CoreDataRequests {
    static var usersByEmail: NSFetchRequest<Usuario> {
        let request = NSFetchRequest<Usuario>(entityName: "Usuario")
        request.sortDescriptors = [NSSortDescriptor(key: "nombreUsuario", ascending: true)]
        return request
    }

    static var productsByName: NSFetchRequest<Product> {
        let request = NSFetchRequest<Product>(entityName: "Product")
        request.sortDescriptors = [NSSortDescriptor(key: "name", ascending: true)]
        return request
    }

    static var productsByStock: NSFetchRequest<Product> {
        let request = NSFetchRequest<Product>(entityName: "Product")
        request.sortDescriptors = [NSSortDescriptor(key: "stock", ascending: true)]
        return request
    }

    static var customersByName: NSFetchRequest<Customer> {
        let request = NSFetchRequest<Customer>(entityName: "Customer")
        request.sortDescriptors = [NSSortDescriptor(key: "name", ascending: true)]
        return request
    }

    static var salesNewestFirst: NSFetchRequest<Sale> {
        let request = NSFetchRequest<Sale>(entityName: "Sale")
        request.sortDescriptors = [NSSortDescriptor(key: "date", ascending: false)]
        return request
    }

    static var locationsNewestFirst: NSFetchRequest<Ubicacion> {
        let request = NSFetchRequest<Ubicacion>(entityName: "Ubicacion")
        request.sortDescriptors = [NSSortDescriptor(key: "fechaRegistro", ascending: false)]
        return request
    }
}
