//! Compile only the code a given Metal entry point can execute.
//!
//! wgpu 24 translates the whole WGSL module for each Metal stage. A growing
//! collection of independent scenes made that quadratic in the number of
//! paintings. Parse WGSL once and link its calls into small, ordinary Naga
//! modules. Keep all bindings, layout, source positions and
//! entry-point attributes intact. wgpu still validates every module.

use std::collections::HashMap;
use wgpu::{
    naga::{self, Arena, Block, Expression, Function, Handle, Module, Statement},
    Device, ShaderModule, ShaderModuleDescriptor, ShaderSource,
};

pub type Stages = HashMap<String, ShaderModule>;

pub fn compile(device: &Device, source: &str) -> Stages {
    let library = naga::front::wgsl::parse_str(source).expect("embedded WGSL");
    link(library)
        .map(|(name, stage)| {
            let module = device.create_shader_module(ShaderModuleDescriptor {
                label: Some(&name),
                source: ShaderSource::Naga(std::borrow::Cow::Owned(stage)),
            });
            (name, module)
        })
        .collect()
}

type Key = Handle<Function>;

struct Linker<'a> {
    original: &'a Arena<Function>,
    ids: Vec<Option<Key>>,
    output: Module,
}

pub(super) fn link(mut library: Module) -> impl Iterator<Item = (String, Module)> {
    // Naga keeps every named type and constant alive. A new Special
    // would otherwise add its local surfaces and palette to hundreds of
    // unrelated Metal libraries. Keep resource names and member names.
    // An anonymous type may already exist, so preserve distinct handles
    // when two structs have an identical layout.
    for (_, constant) in library.constants.iter_mut() {
        constant.name = None;
    }
    let locals: Vec<_> = library
        .types
        .iter()
        .filter(|(id, ty)| {
            ty.name.is_some() && !library.global_variables.iter().any(|(_, g)| g.ty == *id)
        })
        .map(|(id, ty)| (id, ty.clone()))
        .collect();
    for (id, mut ty) in locals {
        ty.name = None;
        if library.types.get(&ty).is_none() {
            library.types.replace(id, ty);
        }
    }
    let functions = std::mem::take(&mut library.functions);
    let entries = std::mem::take(&mut library.entry_points);
    entries.into_iter().map(move |mut entry| {
        let mut stage = Linker {
            original: &functions,
            ids: vec![None; functions.len()],
            output: library.clone(),
        };
        stage.relocate(&mut entry.function);
        let name = entry.name.clone();
        stage.output.entry_points.push(entry);
        naga::compact::compact(&mut stage.output);
        (name, stage.output)
    })
}

impl Linker<'_> {
    // WGSL forbids recursion. Visiting callees first gives Naga the required
    // dependency order. A helper shared by multiple callers is copied once.
    fn resolve(&mut self, id: &mut Key) {
        let index = id.index();
        if let Some(mapped) = self.ids[index] {
            *id = mapped;
            return;
        }
        let mut body = self.original[*id].clone();
        self.relocate(&mut body);
        let mapped = self
            .output
            .functions
            .append(body, self.original.get_span(*id));
        self.ids[index] = Some(mapped);
        *id = mapped;
    }
    fn relocate(&mut self, f: &mut Function) {
        self.calls(&mut f.body);
        for (_, expr) in f.expressions.iter_mut() {
            if let Expression::CallResult(id) = expr {
                self.resolve(id);
            }
        }
    }
    fn calls(&mut self, block: &mut Block) {
        for statement in block.iter_mut() {
            match statement {
                Statement::Call { function, .. } => self.resolve(function),
                Statement::Block(nested) => self.calls(nested),
                Statement::If { accept, reject, .. } => {
                    self.calls(accept);
                    self.calls(reject);
                }
                Statement::Switch { cases, .. } => {
                    for branch in cases {
                        self.calls(&mut branch.body);
                    }
                }
                Statement::Loop {
                    body, continuing, ..
                } => {
                    self.calls(body);
                    self.calls(continuing);
                }
                _ => {}
            }
        }
    }
}
